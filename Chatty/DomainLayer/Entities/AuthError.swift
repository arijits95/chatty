//
//  AuthError.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

/// App-owned auth failures. `AuthRepository` implementations map backend errors (e.g. Firebase) to these.
public enum AuthError: Error, Equatable {
    case invalidPhoneNumber
    case invalidVerificationCode
    case verificationExpired
    case tooManyRequests
    case networkUnavailable
    /// The work was cancelled: the caller's task was cancelled (e.g. the user left the screen), or the user
    /// dismissed a verification step such as reCAPTCHA. Not a failure to show the user.
    case cancelled
    case unknown
}
