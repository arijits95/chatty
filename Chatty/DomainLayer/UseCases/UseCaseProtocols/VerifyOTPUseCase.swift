//
//  VerifyOTPUseCase.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

protocol VerifyOTPUseCase {
    func verifyOTP(_ code: String, for verification: OTPVerificationEntity) async -> AuthState
}
