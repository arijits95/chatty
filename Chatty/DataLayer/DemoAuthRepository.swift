//
//  DemoAuthRepository.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

/// Firebase-free auth for the `demo` environment, tests, and screenshots.
/// SwiftUI previews use fakes defined in Presentation instead (see CLAUDE.md).
/// Any phone number gets an OTP, and `DemoAuthRepository.verificationCode` signs in.
final class DemoAuthRepository: AuthRepository {
    static let verificationCode = "123456"

    private var session: AuthSessionEntity?
    private var observers: [UUID: AsyncStream<AuthSessionEntity?>.Continuation] = [:]

    /// Pass a `session` to start signed in, e.g. to run the demo build or tests as a signed-in user.
    init(session: AuthSessionEntity? = nil) {
        self.session = session
    }

    func requestOTP(for phoneNumber: String) async throws -> OTPVerificationEntity {
        OTPVerificationEntity(verificationId: "demo-verification-\(UUID().uuidString)", phoneNumber: phoneNumber)
    }

    func verifyOTP(_ code: String, for verification: OTPVerificationEntity) async throws -> AuthSessionEntity {
        guard code == Self.verificationCode else {
            throw AuthError.invalidVerificationCode
        }
        let session = AuthSessionEntity(userId: "demo-user-\(verification.phoneNumber)", phoneNumber: verification.phoneNumber)
        updateSession(session)
        return session
    }

    func observeSession() -> AsyncStream<AuthSessionEntity?> {
        let (stream, continuation) = AsyncStream<AuthSessionEntity?>.makeStream()
        let id = UUID()
        observers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.observers[id] = nil
            }
        }
        continuation.yield(session)
        return stream
    }

    func signOut() async throws {
        updateSession(nil)
    }

    private func updateSession(_ session: AuthSessionEntity?) {
        self.session = session
        observers.values.forEach { $0.yield(session) }
    }
}
