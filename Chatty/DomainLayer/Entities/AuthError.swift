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
    case unknown
}
