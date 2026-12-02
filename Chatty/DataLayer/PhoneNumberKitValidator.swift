//
//  PhoneNumberKitValidator.swift
//  Chatty
//
//  Created by Claude on 02/12/26.
//

import Foundation
import PhoneNumberKit

/// Validates phone numbers with PhoneNumberKit, the Swift port of Google's libphonenumber.
final class PhoneNumberKitValidator: PhoneNumberValidator {
    /// Loading libphonenumber's metadata is slow, so it happens on first use, and only once.
    private lazy var utility = PhoneNumberUtility()

    /// `.fixedOrMobile` is a number in a range that a country (such as the US) shares between both.
    private static let textableTypes: Set<PhoneNumberType> = [.mobile, .fixedOrMobile]

    func e164MobileNumber(from phoneNumber: String, regionCode: String) -> String? {
        // `parse` throws for anything that isn't a valid number in libphonenumber's metadata.
        guard let parsed = try? utility.parse(phoneNumber, withRegion: regionCode),
              Self.textableTypes.contains(parsed.type) else {
            return nil
        }
        return utility.format(parsed, toType: .e164)
    }
}
