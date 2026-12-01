// Copyright (c) 2011 The Chromium Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#include "webdriver_element_id.h"

#include "base/values.h"
#include "base/logging.h"

namespace {

// Special dictionary key to identify an element ID to WebDriver atoms and
// remote clients.
const char kWebElementKey[] = "ELEMENT";

// Element reference identifier defined by the W3C WebDriver specification.
const char kW3CWebElementKey[] = "element-6066-11e4-a52e-4f735466cecf";

}  // namespace

namespace webdriver {

const char LocatorType::kClassName[] = "className";
const char LocatorType::kCss[] = "css";
const char LocatorType::kId[] = "id";
const char LocatorType::kLinkText[] = "linkText";
const char LocatorType::kName[] = "name";
const char LocatorType::kPartialLinkText[] = "partialLinkText";
const char LocatorType::kTagName[] = "tagName";
const char LocatorType::kXpath[] = "xpath";

ElementId::ElementId() : is_valid_(false) {}

ElementId::ElementId(const std::string& id) : id_(id), is_valid_(true) {}

ElementId::ElementId(const Value* value) {
    is_valid_ = false;
    if (value->IsType(Value::TYPE_DICTIONARY)) {
        const DictionaryValue* dict = static_cast<const DictionaryValue*>(value);
        is_valid_ = dict->GetString(kWebElementKey, &id_) ||
                    dict->GetString(kW3CWebElementKey, &id_);
    }
}

ElementId::~ElementId() {}

Value* ElementId::ToValue() const {
    CHECK(is_valid_);
    if (id_.empty())
        return Value::CreateNullValue();
    DictionaryValue* element = new DictionaryValue();
    // Both keys are returned, so JSONWire (Selenium 3) and W3C (Selenium 4) clients can read the reference.
    element->SetString(kWebElementKey, id_);
    element->SetString(kW3CWebElementKey, id_);
    return element;
}

bool ElementId::is_valid() const {
    return is_valid_;
}

}  // namespace webdriver

base::Value* ValueConversionTraits<webdriver::ElementId>::CreateValueFrom(
        const webdriver::ElementId& t) {
    return t.ToValue();
}

bool ValueConversionTraits<webdriver::ElementId>::SetFromValue(
        const base::Value* value, webdriver::ElementId* t) {
    webdriver::ElementId id(value);
    if (id.is_valid())
        *t = id;
    return id.is_valid();
}

bool ValueConversionTraits<webdriver::ElementId>::CanConvert(
        const base::Value* value) {
    webdriver::ElementId t;
    return SetFromValue(value, &t);
}
