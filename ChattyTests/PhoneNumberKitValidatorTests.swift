//
//  PhoneNumberKitValidatorTests.swift
//  ChattyTests
//
//  Created by Claude on 02/12/26.
//

import Testing
@testable import Chatty

/// Runs the real libphonenumber metadata, so these cases document what sign-in accepts.
/// Numbers by type come from the metadata's own example numbers.
@MainActor
struct PhoneNumberKitValidatorTests {
    private let sut = PhoneNumberKitValidator()

    @Test(arguments: [
        ("98765 43210", "IN", "+919876543210"),
        ("81234 56789", "IN", "+918123456789"),
        // A national trunk prefix is dropped.
        ("098765 43210", "IN", "+919876543210"),
        ("+91 98765-43210", "IN", "+919876543210"),
        // A number with its own country code ignores the region.
        ("+91 (98765) 43210", "US", "+919876543210"),
        ("07400 123456", "GB", "+447400123456"),
        // Ranges that the metadata lists as both landline and mobile are accepted, so real mobiles in them
        // aren't blocked. All US numbers are like this, and so are some Indian ones.
        ("(201) 555-0123", "US", "+12015550123"),
        ("07410 410123", "IN", "+917410410123")
    ])
    func validMobileNumberReturnsE164(phoneNumber: String, regionCode: String, e164: String) async {
        #expect(await sut.e164MobileNumber(from: phoneNumber, regionCode: regionCode) == e164)
    }

    @Test(arguments: [
        ("", "IN"),
        ("12345", "IN"),
        // One digit short and one digit long for an Indian mobile number.
        ("98765 4321", "IN"),
        ("98765 432100", "IN"),
        // 999 isn't an assigned country code.
        ("+999 98765 43210", "IN"),
        // No country code, and no region to read it in.
        ("98765 43210", "ZZ")
    ])
    func invalidNumberReturnsNil(phoneNumber: String, regionCode: String) async {
        #expect(await sut.e164MobileNumber(from: phoneNumber, regionCode: regionCode) == nil)
    }

    @Test(arguments: [
        // Landlines in Delhi and Mumbai
        ("011 2345 6789", "IN"),
        ("022 2345 6789", "IN"),
        // Toll-free
        ("1800 123 456", "IN"),
        // Landline
        ("01212 345678", "GB"),
        // VoIP
        ("05612 345678", "GB"),
        // Toll-free
        ("(800) 234-5678", "US")
    ])
    func validNumberThatCantReceiveTextsReturnsNil(phoneNumber: String, regionCode: String) async {
        #expect(await sut.e164MobileNumber(from: phoneNumber, regionCode: regionCode) == nil)
    }

    @Test func validatesTheSameAfterPreload() async {
        await sut.preload()
        // A second preload is a no-op.
        await sut.preload()

        #expect(await sut.e164MobileNumber(from: "98765 43210", regionCode: "IN") == "+919876543210")
        #expect(await sut.e164MobileNumber(from: "011 2345 6789", regionCode: "IN") == nil)
    }
}
