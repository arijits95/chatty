//
//  L10n.swift
//  Chatty
//
//  Created by Claude on 02/12/26.
//

import Foundation

/// Every piece of text the app shows or reads out, already localized. Use it through `L10n` rather
/// than a literal (see CLAUDE.md).
///
/// The English text is each string's `defaultValue`. Xcode copies the keys into `Localizable.xcstrings`
/// when it builds, and translations are added there.
enum L10n {

    enum Common {
        static var loading: String {
            String(localized: "common.loading", defaultValue: "Loading",
                   comment: "Accessibility label for a spinner while the app works out what to show.")
        }
    }

    enum PhoneNumberEntry {
        static var title: String {
            String(localized: "phoneNumberEntry.title", defaultValue: "Sign In",
                   comment: "Title of the phone number sign-in screen.")
        }
        static var instructions: String {
            String(localized: "phoneNumberEntry.instructions",
                   defaultValue: "Enter your phone number and we'll text you a 6-digit code.",
                   comment: "Explains the phone number sign-in screen.")
        }
        static var phoneNumberField: String {
            String(localized: "phoneNumberEntry.phoneNumberField", defaultValue: "Phone number",
                   comment: "Placeholder and accessibility label of the phone number field.")
        }
        static var countryCode: String {
            String(localized: "phoneNumberEntry.countryCode", defaultValue: "Country code",
                   comment: "Accessibility label of the country code picker.")
        }

        /// A calling code as shown on the picker, e.g. "+91".
        static func callingCode(_ digits: String) -> String {
            String(localized: "phoneNumberEntry.callingCode", defaultValue: "+\(digits)",
                   comment: "Country code picker button, next to the flag. 1: calling code digits.")
        }

        /// One country in the picker, e.g. "🇮🇳 India (+91)".
        static func countryOption(flag: String, name: String, callingCode: String) -> String {
            String(localized: "phoneNumberEntry.countryOption", defaultValue: "\(flag) \(name) (+\(callingCode))",
                   comment: "A country in the country code picker. 1: flag emoji, 2: country name, 3: calling code digits.")
        }

        /// What VoiceOver reads for a country, e.g. "India, +91".
        static func countryAccessibilityValue(name: String, callingCode: String) -> String {
            String(localized: "phoneNumberEntry.countryAccessibilityValue", defaultValue: "\(name), +\(callingCode)",
                   comment: "Spoken country code. 1: country name, 2: calling code digits.")
        }

        static var sendCode: String {
            String(localized: "phoneNumberEntry.sendCode", defaultValue: "Send Code",
                   comment: "Button that texts the user a sign-in code.")
        }
        static var sendingCode: String {
            String(localized: "phoneNumberEntry.sendingCode", defaultValue: "Sending Code…",
                   comment: "Send Code button while the request is in flight.")
        }

        static func codeSent(to phoneNumber: String) -> String {
            String(localized: "phoneNumberEntry.codeSent", defaultValue: "Code sent to \(phoneNumber).",
                   comment: "Shown after the sign-in code is sent. 1: the phone number in E.164 form.")
        }

        static var invalidMobileNumber: String {
            String(localized: "phoneNumberEntry.error.invalidMobileNumber",
                   defaultValue: "That doesn't look like a valid mobile number. Check it and try again.",
                   comment: "Error when the number isn't a valid mobile number.")
        }
        static var tooManyRequests: String {
            String(localized: "phoneNumberEntry.error.tooManyRequests",
                   defaultValue: "Too many attempts. Wait a few minutes, then try again.",
                   comment: "Error when the backend rate-limits sign-in codes.")
        }
        static var offline: String {
            String(localized: "phoneNumberEntry.error.offline",
                   defaultValue: "You're offline. Check your connection and try again.",
                   comment: "Error when there's no network connection.")
        }
        static var sendFailed: String {
            String(localized: "phoneNumberEntry.error.sendFailed",
                   defaultValue: "Couldn't send the code. Please try again.",
                   comment: "Error when sending the code fails for any other reason.")
        }
    }
}
