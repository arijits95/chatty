//
//  AuthState.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

/// Where the user is in the phone OTP sign-in flow.
public enum AuthState: Equatable {
    case unauthenticated
    case otpRequested(OTPVerificationEntity)
    case authenticated(AuthSessionEntity)
    case failed(AuthError)
}

extension AuthState {
    /// Maps an observed session to a state: a session means signed in, `nil` means signed out.
    init(session: AuthSessionEntity?) {
        if let session {
            self = .authenticated(session)
        } else {
            self = .unauthenticated
        }
    }
}
