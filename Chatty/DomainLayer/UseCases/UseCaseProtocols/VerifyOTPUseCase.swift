//
//  VerifyOTPUseCase.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

protocol VerifyOTPUseCase {
    /// Returns `.authenticated` on success. On `.failed`, keep `verification` so the user can correct the code
    /// and try again. After `.verificationExpired`, request a new code instead.
    func verifyOTP(_ code: String, for verification: OTPVerificationEntity) async -> AuthState
}
