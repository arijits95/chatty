//
//  PhoneNumberKitValidator.swift
//  Chatty
//
//  Created by Claude on 02/12/26.
//

import Foundation
import PhoneNumberKit

/// Validates phone numbers with PhoneNumberKit, the Swift port of Google's libphonenumber.
///
/// An actor, so loading the metadata and parsing numbers both run off the main actor.
actor PhoneNumberKitValidator: PhoneNumberValidator {
    private var utility: PhoneNumberUtility?

    /// `.fixedOrMobile` is a number in a range that a country (such as the US) shares between both.
    private let textableTypes: Set<PhoneNumberType> = [.mobile, .fixedOrMobile]

    /// Loads libphonenumber's metadata, which takes a noticeable moment. Start it at launch so the first
    /// validation doesn't wait for it. Validating before it finishes loads the metadata then.
    func preload() {
        _ = loadedUtility()
    }

    func e164MobileNumber(from phoneNumber: String, regionCode: String) -> String? {
        let utility = loadedUtility()
        // `parse` throws for anything that isn't a valid number in libphonenumber's metadata.
        guard let parsed = try? utility.parse(phoneNumber, withRegion: regionCode),
              textableTypes.contains(parsed.type) else {
            return nil
        }
        return utility.format(parsed, toType: .e164)
    }

    private func loadedUtility() -> PhoneNumberUtility {
        if let utility {
            return utility
        }
        let loaded = PhoneNumberUtility()
        utility = loaded
        return loaded
    }
}
