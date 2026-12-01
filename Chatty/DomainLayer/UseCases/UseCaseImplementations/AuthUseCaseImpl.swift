//
//  AuthUseCaseImpl.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

/// Runs the phone OTP flow against `AuthRepository` and reports every outcome as an `AuthState`,
/// so callers never handle raw backend errors.
final class AuthUseCaseImpl: RequestOTPUseCase, VerifyOTPUseCase, ObserveAuthStateUseCase, SignOutUseCase {

    private let repository: AuthRepository

    init(repository: AuthRepository) {
        self.repository = repository
    }

    func requestOTP(for phoneNumber: String) async -> AuthState {
        guard let phoneNumber = Self.normalizedPhoneNumber(phoneNumber) else {
            return .failed(.invalidPhoneNumber)
        }
        do {
            return .otpRequested(try await repository.requestOTP(for: phoneNumber))
        } catch {
            return Self.failedState(for: error)
        }
    }

    func verifyOTP(_ code: String, for verification: OTPVerificationEntity) async -> AuthState {
        let code = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isValidVerificationCode(code) else {
            return .failed(.invalidVerificationCode)
        }
        do {
            return .authenticated(try await repository.verifyOTP(code, for: verification))
        } catch {
            return Self.failedState(for: error)
        }
    }

    func observeAuthState() -> AsyncStream<AuthState> {
        let sessions = repository.observeSession()
        return AsyncStream { continuation in
            let task = Task {
                for await session in sessions {
                    continuation.yield(AuthState(session: session))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    func signOut() async -> AuthState {
        do {
            try await repository.signOut()
            return .unauthenticated
        } catch {
            return Self.failedState(for: error)
        }
    }

    // MARK: - Helpers

    private static func failedState(for error: Error) -> AuthState {
        if error is CancellationError {
            return .failed(.cancelled)
        }
        return .failed(error as? AuthError ?? .unknown)
    }

    /// Strips whitespace and `-().` and returns the number in E.164 form (`+`, then 7–15 digits
    /// not starting with 0), or `nil` if it isn't one.
    private static func normalizedPhoneNumber(_ input: String) -> String? {
        let stripped = input.filter { !$0.isWhitespace && !"-().".contains($0) }
        guard stripped.first == "+" else { return nil }
        let digits = stripped.dropFirst()
        guard (7...15).contains(digits.count),
              digits.first != "0",
              digits.allSatisfy(\.isASCIIDigit) else {
            return nil
        }
        return stripped
    }

    /// Firebase SMS codes, including fixed codes for test numbers, are six digits.
    private static func isValidVerificationCode(_ code: String) -> Bool {
        code.count == 6 && code.allSatisfy(\.isASCIIDigit)
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
