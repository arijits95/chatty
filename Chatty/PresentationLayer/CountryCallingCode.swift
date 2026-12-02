//
//  CountryCallingCode.swift
//  Chatty
//
//  Created by Claude on 02/12/26.
//

import Foundation

/// A country the phone number screen offers, with its international calling code.
struct CountryCallingCode: Identifiable, Hashable {
    /// ISO 3166-1 alpha-2 region code, e.g. `IN`.
    let regionCode: String
    /// Digits only, without the leading `+`, e.g. `91`.
    let callingCode: String

    var id: String { regionCode }

    /// The country's name in the user's language.
    var name: String {
        Locale.current.localizedString(forRegionCode: regionCode) ?? regionCode
    }

    /// The flag emoji, made from the region code's regional indicator symbols.
    var flag: String {
        let scalars = regionCode.unicodeScalars.compactMap { Unicode.Scalar(0x1F1A5 + $0.value) }
        return String(String.UnicodeScalarView(scalars))
    }
}

extension CountryCallingCode {
    static let india = CountryCallingCode(regionCode: "IN", callingCode: "91")

    /// The countries sign-in offers. It starts with India only; add more here.
    static let supported: [CountryCallingCode] = [.india]

    /// The country for `regionCode` (the phone's region) if sign-in offers it, otherwise India.
    static func defaultCountry(forRegion regionCode: String?) -> CountryCallingCode {
        supported.first { $0.regionCode == regionCode } ?? .india
    }
}
