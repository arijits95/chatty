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
    private let phoneNumberValidator: PhoneNumberValidator

    init(repository: AuthRepository, phoneNumberValidator: PhoneNumberValidator) {
        self.repository = repository
        self.phoneNumberValidator = phoneNumberValidator
    }

    func requestOTP(for phoneNumber: String, regionCode: String) async -> AuthState {
        guard let phoneNumber = await phoneNumberValidator.e164MobileNumber(from: phoneNumber, regionCode: regionCode) else {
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

    /// Firebase SMS codes, including fixed codes for test numbers, are six digits.
    private static func isValidVerificationCode(_ code: String) -> Bool {
        code.count == 6 && code.allSatisfy(\.isASCIIDigit)
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
