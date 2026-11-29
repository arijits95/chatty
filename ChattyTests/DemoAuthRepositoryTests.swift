//
//  DemoAuthRepositoryTests.swift
//  ChattyTests
//
//  Created by Claude on 29/11/26.
//

import Testing
@testable import Chatty

@MainActor
struct DemoAuthRepositoryTests {
    private let phoneNumber = "+918888888888"

    @Test func demoCodeSignsInAndNotifiesObservers() async throws {
        let sut = DemoAuthRepository()
        var sessions = sut.observeSession().makeAsyncIterator()
        let initial = await sessions.next()
        #expect(initial == .some(nil))

        let verification = try await sut.requestOTP(for: phoneNumber)
        let session = try await sut.verifyOTP(DemoAuthRepository.verificationCode, for: verification)

        #expect(session.phoneNumber == phoneNumber)
        let update = await sessions.next()
        #expect(update == .some(session))
    }

    @Test func wrongCodeThrowsInvalidVerificationCode() async throws {
        let sut = DemoAuthRepository()
        let verification = try await sut.requestOTP(for: phoneNumber)

        await #expect(throws: AuthError.invalidVerificationCode) {
            try await sut.verifyOTP("000000", for: verification)
        }
    }

    @Test func signOutNotifiesObserversWithNilSession() async throws {
        let session = AuthSessionEntity(userId: "demo-user", phoneNumber: phoneNumber)
        let sut = DemoAuthRepository(session: session)
        var sessions = sut.observeSession().makeAsyncIterator()
        let initial = await sessions.next()
        #expect(initial == .some(session))

        try await sut.signOut()

        let update = await sessions.next()
        #expect(update == .some(nil))
    }
}
