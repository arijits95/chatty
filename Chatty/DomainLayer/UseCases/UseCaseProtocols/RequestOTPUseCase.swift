//
//  RequestOTPUseCase.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

protocol RequestOTPUseCase {
    /// Validates `phoneNumber` and sends it an OTP.
    ///
    /// `phoneNumber` is the text as typed. Without a leading `+` and country code, it's read as a number
    /// from `regionCode` (ISO 3166-1 alpha-2, e.g. `IN`). Returns `.otpRequested` or `.failed`.
    func requestOTP(for phoneNumber: String, regionCode: String) async -> AuthState
}
