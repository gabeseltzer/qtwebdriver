// Copyright (c) 2012 The Chromium Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#include "webdriver_error.h"

#include <sstream>

namespace webdriver {

namespace {

// Returns the string equivalent of the given ErrorCode.
const char* DefaultMessageForErrorCode(ErrorCode code) {
  switch (code) {
    case kSuccess:
      return "Success";
    case kNoSuchElement:
      return "The element could not be found";
    case kNoSuchFrame:
      return "The frame could not be found";
    case kUnknownCommand:
      return "Unknown command";
    case kStaleElementReference:
      return "Element reference is invalid";
    case kElementNotVisible:
      return "Element is not visible";
    case kInvalidElementState:
      return "Element is in an invalid state";
    case kUnknownError:
      return "Unknown error";
    case kElementNotSelectable:
      return "Element is not selectable";
    case kXPathLookupError:
      return "XPath lookup error";
    case kTimeout:
      return "Timed out error";
    case kNoSuchWindow:
      return "The window could not be found";
    case kInvalidCookieDomain:
      return "The cookie domain is invalid";
    case kUnableToSetCookie:
      return "Unable to set cookie";
    case kUnexpectedAlertOpen:
      return "An open modal dialog blocked the operation";
    case kNoAlertOpenError:
      return "No JavaScript modal dialog is open";
    case kScriptTimeout:
      return "Timed out waiting for asyncrhonous script";
    case kJavaScriptError:
      return "JavaScript error";
    case kInvalidSelector:
      return "The selector is invalid or not supported";
    case kMoveTargetOutOfBounds:
      return "Move target is out of bounds";
    case kCommandNotSupported:
      return "Command is not supported";
    default:
      return "<unknown>";
  }
}

}  // namespace

const char* ErrorCodeToW3CError(ErrorCode code) {
  switch (code) {
    case kNoSuchElement:
      return "no such element";
    case kNoSuchFrame:
      return "no such frame";
    case kUnknownCommand:
      return "unknown command";
    case kStaleElementReference:
      return "stale element reference";
    case kElementNotVisible:
    case kElementNotSelectable:
      return "element not interactable";
    case kInvalidElementState:
      return "invalid element state";
    case kJavaScriptError:
      return "javascript error";
    case kXPathLookupError:
    case kInvalidSelector:
      return "invalid selector";
    case kTimeout:
      return "timeout";
    case kNoSuchWindow:
      return "no such window";
    case kInvalidCookieDomain:
      return "invalid cookie domain";
    case kUnableToSetCookie:
      return "unable to set cookie";
    case kUnexpectedAlertOpen:
      return "unexpected alert open";
    case kNoAlertOpenError:
      return "no such alert";
    case kScriptTimeout:
      return "script timeout";
    case kMoveTargetOutOfBounds:
      return "move target out of bounds";
    case kCommandNotSupported:
      return "unsupported operation";
    case kBadRequest:
      return "invalid argument";
    case kSessionNotFound:
      return "invalid session id";
    case kMethodNotAllowed:
      return "unknown method";
    case kUnknownError:
    case kInternalServerError:
    default:
      return "unknown error";
  }
}

int ErrorCodeToW3CHttpStatus(ErrorCode code) {
  switch (code) {
    case kNoSuchElement:
    case kNoSuchFrame:
    case kUnknownCommand:
    case kStaleElementReference:
    case kNoSuchWindow:
    case kNoAlertOpenError:
    case kSessionNotFound:
      return 404;
    case kElementNotVisible:
    case kElementNotSelectable:
    case kInvalidElementState:
    case kXPathLookupError:
    case kInvalidSelector:
    case kInvalidCookieDomain:
    case kBadRequest:
      return 400;
    case kMethodNotAllowed:
      return 405;
    default:
      return 500;
  }
}

Error::Error(ErrorCode code)
    : code_(code),
      details_(DefaultMessageForErrorCode(code)) {
}

Error::Error(ErrorCode code, const std::string& details)
    : code_(code), details_(details) {
}

Error::~Error() {
}

void Error::AddDetails(const std::string& details) {
    details_ = details + ";\n " + details_;
}

ErrorCode Error::code() const {
    return code_;
}

const std::string& Error::details() const {
    return details_;
}

}  // namespace webdriver
