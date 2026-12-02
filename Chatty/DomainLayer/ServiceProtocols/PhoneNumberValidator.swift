//
//  PhoneNumberValidator.swift
//  Chatty
//
//  Created by Claude on 02/12/26.
//

import Foundation

/// Checks phone numbers against real numbering plans. Data implements it with libphonenumber.
///
/// `nonisolated` and `async`, so an implementation can do the work off the main actor.
nonisolated protocol PhoneNumberValidator: Sendable {
    /// Returns `phoneNumber` in E.164 form (e.g. `+918888888888`) if it's a valid mobile number, otherwise `nil`.
    ///
    /// Sign-in texts a code, so landline, toll-free and other numbers that can't receive one are rejected.
    /// Where a country's plan doesn't tell mobiles from landlines (such as the US), the number is accepted.
    ///
    /// `phoneNumber` is the text as typed, so it may contain spaces, dashes or a national trunk prefix
    /// such as `0`. Without a leading `+` and country code, it's read as a number from `regionCode`
    /// (ISO 3166-1 alpha-2, e.g. `IN`).
    func e164MobileNumber(from phoneNumber: String, regionCode: String) async -> String?
}
