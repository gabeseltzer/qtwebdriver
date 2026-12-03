// Copyright (c) 2011 The Chromium Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#include "commands/find_element_commands.h"

#include "base/values.h"
#include "base/bind.h"
#include "commands/response.h"
#include "webdriver_element_id.h"
#include "webdriver_error.h"
#include "webdriver_session.h"
#include "webdriver_view_executor.h"

namespace webdriver {

namespace {

// The widget and QML views have no DOM, so a CSS selector can only be resolved when it is one of the
// simple forms that clients generate for By.id, By.name and By.className (see the table in
// ConvertCssSelector()). The helpers below parse exactly those forms.

bool IsHexDigit(char c) {
    return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F');
}

bool IsCssWhitespace(char c) {
    return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\f';
}

void AppendUtf8(unsigned long code_point, std::string* out) {
    if (code_point == 0 || code_point > 0x10FFFF || (code_point >= 0xD800 && code_point <= 0xDFFF))
        code_point = 0xFFFD;
    if (code_point < 0x80) {
        out->push_back(static_cast<char>(code_point));
    } else if (code_point < 0x800) {
        out->push_back(static_cast<char>(0xC0 | (code_point >> 6)));
        out->push_back(static_cast<char>(0x80 | (code_point & 0x3F)));
    } else if (code_point < 0x10000) {
        out->push_back(static_cast<char>(0xE0 | (code_point >> 12)));
        out->push_back(static_cast<char>(0x80 | ((code_point >> 6) & 0x3F)));
        out->push_back(static_cast<char>(0x80 | (code_point & 0x3F)));
    } else {
        out->push_back(static_cast<char>(0xF0 | (code_point >> 18)));
        out->push_back(static_cast<char>(0x80 | ((code_point >> 12) & 0x3F)));
        out->push_back(static_cast<char>(0x80 | ((code_point >> 6) & 0x3F)));
        out->push_back(static_cast<char>(0x80 | (code_point & 0x3F)));
    }
}

// Reads the escape sequence that starts after the backslash at s[*pos - 1] and appends the
// character it stands for: "\x" is x, "\HHHHHH " is the code point with that hex value (up to 6 digits,
// optionally followed by one whitespace). Returns false if the backslash is the last character.
bool ReadEscape(const std::string& s, size_t* pos, std::string* out) {
    if (*pos >= s.size())
        return false;
    if (!IsHexDigit(s[*pos])) {
        out->push_back(s[(*pos)++]);
        return true;
    }
    unsigned long code_point = 0;
    for (int digits = 0; digits < 6 && *pos < s.size() && IsHexDigit(s[*pos]); ++digits, ++(*pos)) {
        const char c = s[*pos];
        code_point = code_point * 16 + (c <= '9' ? c - '0' : (c | 0x20) - 'a' + 10);
    }
    if (*pos < s.size() && IsCssWhitespace(s[*pos]))
        ++(*pos);
    AppendUtf8(code_point, out);
    return true;
}

// Parses a whole string as one CSS identifier (letters, digits, '_', '-', non ASCII characters and
// escape sequences). Returns false for anything else, e.g. "a b", "a.b" or "a:hover".
bool ParseIdentifier(const std::string& s, size_t pos, std::string* out) {
    out->clear();
    while (pos < s.size()) {
        const unsigned char c = static_cast<unsigned char>(s[pos]);
        if (c == '\\') {
            ++pos;
            if (!ReadEscape(s, &pos, out))
                return false;
        } else if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') ||
                   c == '_' || c == '-' || c >= 0x80) {
            out->push_back(static_cast<char>(c));
            ++pos;
        } else {
            return false;
        }
    }
    return !out->empty();
}

void SkipWhitespace(const std::string& s, size_t* pos) {
    while (*pos < s.size() && IsCssWhitespace(s[*pos]))
        ++(*pos);
}

// Parses an attribute selector of the form [name="value"] (also with single quotes or an unquoted
// identifier value, optional "*" in front, optional spaces around the name and the "=").
bool ParseAttributeSelector(const std::string& s, std::string* attribute, std::string* value) {
    size_t pos = 0;
    if (pos < s.size() && s[pos] == '*')
        ++pos;
    if (pos >= s.size() || s[pos] != '[')
        return false;
    ++pos;
    SkipWhitespace(s, &pos);

    const size_t name_start = pos;
    while (pos < s.size() && ((s[pos] >= 'a' && s[pos] <= 'z') || (s[pos] >= 'A' && s[pos] <= 'Z') ||
                              s[pos] == '-' || s[pos] == '_'))
        ++pos;
    *attribute = s.substr(name_start, pos - name_start);
    SkipWhitespace(s, &pos);
    if (attribute->empty() || pos >= s.size() || s[pos] != '=')
        return false;
    ++pos;
    SkipWhitespace(s, &pos);
    if (pos >= s.size())
        return false;

    value->clear();
    const char quote = s[pos];
    if (quote == '"' || quote == '\'') {
        ++pos;
        for (;;) {
            if (pos >= s.size())
                return false;
            const char c = s[pos++];
            if (c == quote)
                break;
            if (c == '\\') {
                if (!ReadEscape(s, &pos, value))
                    return false;
            } else {
                value->push_back(c);
            }
        }
    } else {
        // Unquoted value: an identifier, up to the closing bracket.
        const size_t value_start = pos;
        while (pos < s.size() && s[pos] != ']' && !IsCssWhitespace(s[pos]))
            ++pos;
        if (!ParseIdentifier(s.substr(value_start, pos - value_start), 0, value))
            return false;
    }

    SkipWhitespace(s, &pos);
    return pos + 1 == s.size() && s[pos] == ']';
}

// Maps the CSS selectors that WebDriver clients generate for By.id, By.name and By.className to the
// locator types of the views. Any other selector is returned as LocatorType::kCss.
//
//   Client          By.id("x")           By.name("x")           By.className("x")
//   Java            #x                   *[name='x']            .x
//   C#              #x                   *[name ="x"]           .x
//   Python          [id="x"]             [name="x"]             .x
//
// Java and C# escape special characters of the value, also '-' ("btn-hello" becomes "btn\-hello"),
// and Python does not escape anything. A leading digit is sent as a hex escape ("1a" is "\31 a").
void ConvertCssSelector(std::string* locator, std::string* query) {
    std::string value;
    std::string attribute;
    const char first = query->empty() ? '\0' : (*query)[0];
    if (first == '#' && ParseIdentifier(*query, 1, &value)) {
        *locator = LocatorType::kId;
    } else if (first == '.' && ParseIdentifier(*query, 1, &value)) {
        *locator = LocatorType::kClassName;
    } else if (ParseAttributeSelector(*query, &attribute, &value) &&
               (attribute == "id" || attribute == "name")) {
        *locator = (attribute == "id") ? LocatorType::kId : LocatorType::kName;
    } else {
        *locator = LocatorType::kCss;
        return;
    }
    *query = value;
}

}  // namespace

FindElementCommand::FindElementCommand(
    const std::vector<std::string>& path_segments,
    const DictionaryValue* const parameters,
    const bool find_one_element)
    : ViewCommand(path_segments, parameters),
      find_one_element_(find_one_element) {}

FindElementCommand::~FindElementCommand() {}

bool FindElementCommand::DoesPost() const {
    return true;
}

void FindElementCommand::ExecutePost(Response* const response) {
    std::string locator, query;
    if (!GetStringParameter("using", &locator) ||
        !GetStringParameter("value", &query)) {
            response->SetError(new Error(
                kBadRequest,
                "Request is missing required 'using' and/or 'value' data"));
        return;
    }

    if (locator == "class name") {
        locator = LocatorType::kClassName;
    } else if (locator == "css selector") {
        ConvertCssSelector(&locator, &query);
    } else if (locator == "link text") {
        locator = LocatorType::kLinkText;
    } else if (locator == "partial link text") {
        locator = LocatorType::kPartialLinkText;
    } else if (locator == "tag name") {
        locator = LocatorType::kTagName;
    }
    // The other locators do not need conversion. If the client supplied an
    // invalid locator, let it fail in the atom.

    // Searching under a custom root if the URL pattern is
    // "/session/$session/element/$id/element(s)"
    ElementId root_element(GetPathVariable(4));

    if (find_one_element_) {
        ElementId element;
        Error* error = NULL;

        session_->RunSessionTask(base::Bind(
            &ViewCmdExecutor::FindElement,
            base::Unretained(executor_.get()),
            root_element,
            locator,
            query,
            &element,
            &error));

        if (error) {
            response->SetError(error);
            return;
        }
        response->SetValue(element.ToValue());
    } else {
        std::vector<ElementId> elements;
        Error* error = NULL;

        session_->RunSessionTask(base::Bind(
            &ViewCmdExecutor::FindElements,
            base::Unretained(executor_.get()),
            root_element,
            locator,
            query,
            &elements,
            &error));
        
        if (error) {
            response->SetError(error);
            return;
        }
        ListValue* element_list = new ListValue();
        for (size_t i = 0; i < elements.size(); ++i)
            element_list->Append(elements[i].ToValue());
        response->SetValue(element_list);
    }
    response->SetStatus(kSuccess);
}

}  // namespace webdriver
