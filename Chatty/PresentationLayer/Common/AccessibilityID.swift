//
//  AccessibilityID.swift
//  Chatty
//
//  Created by Claude on 02/12/26.
//

import Foundation

/// Accessibility identifiers, which UI tests use to find elements. Users never see or hear them,
/// so they aren't localized. Every interactive element and status message gets one (see CLAUDE.md).
enum AccessibilityID {

    enum AppRoot {
        static let loading = "appRoot.loading"
    }

    enum PhoneNumberEntry {
        static let instructions = "phoneNumberEntry.instructions"
        static let countryCodePicker = "phoneNumberEntry.countryCodePicker"
        static let phoneNumberField = "phoneNumberEntry.phoneNumberField"
        static let errorMessage = "phoneNumberEntry.errorMessage"
        static let codeSentMessage = "phoneNumberEntry.codeSentMessage"
        static let sendCodeButton = "phoneNumberEntry.sendCodeButton"
    }
}
