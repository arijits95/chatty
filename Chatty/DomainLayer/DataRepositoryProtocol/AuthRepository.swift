//
//  AuthRepository.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

/// Phone OTP authentication backend. Implementations throw `AuthError`.
protocol AuthRepository {
    /// Sends an OTP to `phoneNumber` (E.164, e.g. `+918888888888`).
    func requestOTP(for phoneNumber: String) async throws -> OTPVerificationEntity
    /// Confirms `code` for a pending verification and signs the user in.
    func verifyOTP(_ code: String, for verification: OTPVerificationEntity) async throws -> AuthSessionEntity
    /// Emits the current session immediately, then every change. `nil` means signed out.
    func observeSession() -> AsyncStream<AuthSessionEntity?>
    func signOut() async throws
}
