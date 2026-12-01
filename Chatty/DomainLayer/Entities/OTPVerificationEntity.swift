//
//  OTPVerificationEntity.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

/// A pending OTP challenge, returned when a code is sent and needed to verify it.
public struct OTPVerificationEntity: Equatable {
    public var verificationId: String
    public var phoneNumber: String
}
