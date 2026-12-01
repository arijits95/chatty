//
//  AuthState.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

/// Where the user is in the phone OTP sign-in flow.
///
/// `ObserveAuthStateUseCase` only ever emits `.unauthenticated` or `.authenticated`, and app routing follows
/// that stream. The other cases are the result of a single call (`requestOTP`, `verifyOTP`, `signOut`) and
/// belong to the screen that made it. `.failed` deliberately carries only the error: the OTP screen keeps the
/// `OTPVerificationEntity` it was opened with and retries with it.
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
