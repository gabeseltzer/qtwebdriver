// Copyright (c) 2012 The Chromium Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#include "commands/response.h"

#include "base/base64.h"
#include "base/json/json_writer.h"
#include "base/memory/scoped_ptr.h"
#include "base/values.h"
#include "base/logging.h"

using base::DictionaryValue;
using base::Value;

namespace webdriver {

namespace {

// Error message taken from:
// http://code.google.com/p/selenium/wiki/JsonWireProtocol#Response_Status_Codes
const char kStatusKey[] = "status";
const char kValueKey[] = "value";
const char kMessageKey[] = "message";
const char kSessionIdKey[] = "sessionId";
const char kW3CErrorKey[] = "error";
const char kW3CStacktraceKey[] = "stacktrace";

}  // namespace

Response::Response() : w3c_(true), is_error_(false) {
    SetStatus(kSuccess);
    SetValue(new DictionaryValue());
}

Response::~Response() {}

ErrorCode Response::GetStatus() const {
    int status;
    if (!data_.GetInteger(kStatusKey, &status))
        NOTREACHED();
    return static_cast<ErrorCode>(status);
}

void Response::SetStatus(ErrorCode status) {
    is_error_ = false;
    data_.SetInteger(kStatusKey, status);
}

const Value* Response::GetValue() const {
    const Value* out = NULL;
    data_.Get(kValueKey, &out);
    return out;
}

void Response::SetValue(Value* value) {
    data_.Set(kValueKey, value);
}

void Response::SetError(Error* error) {
    DictionaryValue* error_dict = new DictionaryValue();
    error_dict->SetString(kMessageKey, error->details());

    SetStatus(error->code());
    SetValue(error_dict);
    is_error_ = true;
    delete error;
}

bool Response::IsError() const {
    return is_error_;
}

void Response::SetW3C(bool w3c) {
    w3c_ = w3c;
}

bool Response::IsW3C() const {
    return w3c_;
}

void Response::SetField(const std::string& key, Value* value) {
    data_.Set(key, value);
}

const Value* Response::GetDictionary() const {
    return &data_;
}

std::string Response::ToJSON() const {
    std::string json;
    const Value* output = &data_;
    scoped_ptr<DictionaryValue> w3c_data;

    if (w3c_) {
        // W3C format has neither the legacy "status" nor a top level "sessionId";
        // errors are reported as {"value": {"error", "message", "stacktrace"}}.
        w3c_data.reset(data_.DeepCopy());
        w3c_data->RemoveWithoutPathExpansion(kStatusKey, NULL);
        w3c_data->RemoveWithoutPathExpansion(kSessionIdKey, NULL);

        if (is_error_) {
            std::string message;
            const DictionaryValue* value = NULL;
            if (data_.GetDictionary(kValueKey, &value))
                value->GetString(kMessageKey, &message);

            DictionaryValue* error_dict = new DictionaryValue();
            error_dict->SetString(kW3CErrorKey, ErrorCodeToW3CError(GetStatus()));
            error_dict->SetString(kMessageKey, message);
            error_dict->SetString(kW3CStacktraceKey, "");
            w3c_data->Set(kValueKey, error_dict);
        }
        output = w3c_data.get();
    }

    // The |Value| classes do not support int64 and in rare cases we need to
    // return one. We do this by using a double and passing in the special
    // option so that the JSONWriter doesn't add '.0' to the end and confuse
    // the WebDriver client.
    base::JSONWriter::WriteWithOptions(
        output, base::JSONWriter::OPTIONS_OMIT_DOUBLE_TYPE_PRESERVATION, &json);
    return json;
}

}  // namespace webdriver
