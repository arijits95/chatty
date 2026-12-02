//
//  CountryCallingCodeTests.swift
//  ChattyTests
//
//  Created by Claude on 02/12/26.
//

import Testing
@testable import Chatty

@MainActor
struct CountryCallingCodeTests {
    @Test func flagIsBuiltFromRegionCode() {
        #expect(CountryCallingCode.india.flag == "🇮🇳")
        #expect(CountryCallingCode(regionCode: "GB", callingCode: "44").flag == "🇬🇧")
    }

    @Test func defaultCountryIsPhoneRegionWhenOffered() {
        #expect(CountryCallingCode.defaultCountry(forRegion: "IN") == .india)
    }

    @Test(arguments: ["US", "", nil] as [String?])
    func defaultCountryFallsBackToIndia(regionCode: String?) {
        #expect(CountryCallingCode.defaultCountry(forRegion: regionCode) == .india)
    }
}
