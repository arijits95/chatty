//
//  AuthUseCaseTests.swift
//  ChattyTests
//
//  Created by Claude on 29/11/26.
//

import Testing
@testable import Chatty

@MainActor
struct AuthUseCaseTests {
    private let verification = OTPVerificationEntity(verificationId: "verification-1", phoneNumber: "+918888888888")
    private let session = AuthSessionEntity(userId: "user-1", phoneNumber: "+918888888888")

    // MARK: - Request OTP

    @Test func requestOTPNormalizesPhoneNumberAndReturnsOTPRequested() async {
        let repository = MockAuthRepository(requestOTPResult: .success(verification))
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.requestOTP(for: " +91 (888) 888-8888 ")

        #expect(state == .otpRequested(verification))
        #expect(repository.requestedPhoneNumbers == ["+918888888888"])
    }

    @Test(arguments: ["", "8888888888", "+0123456789", "+91 88888 abcde", "+123456", "+1234567890123456"])
    func requestOTPRejectsInvalidPhoneNumberWithoutCallingRepository(phoneNumber: String) async {
        let repository = MockAuthRepository()
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.requestOTP(for: phoneNumber)

        #expect(state == .failed(.invalidPhoneNumber))
        #expect(repository.requestedPhoneNumbers.isEmpty)
    }

    @Test func requestOTPPassesThroughRepositoryAuthError() async {
        let repository = MockAuthRepository(requestOTPResult: .failure(AuthError.tooManyRequests))
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.requestOTP(for: "+918888888888")

        #expect(state == .failed(.tooManyRequests))
    }

    @Test func requestOTPMapsNonAuthErrorsToUnknown() async {
        let repository = MockAuthRepository(requestOTPResult: .failure(UnexpectedError()))
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.requestOTP(for: "+918888888888")

        #expect(state == .failed(.unknown))
    }

    @Test func requestOTPMapsCancellationToCancelled() async {
        let repository = MockAuthRepository(requestOTPResult: .failure(CancellationError()))
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.requestOTP(for: "+918888888888")

        #expect(state == .failed(.cancelled))
    }

    // MARK: - Verify OTP

    @Test func verifyOTPTrimsCodeAndReturnsAuthenticated() async {
        let repository = MockAuthRepository(verifyOTPResult: .success(session))
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.verifyOTP(" 123456\n", for: verification)

        #expect(state == .authenticated(session))
        #expect(repository.verifiedCodes == ["123456"])
    }

    @Test(arguments: ["", "12345", "1234567", "12a456"])
    func verifyOTPRejectsMalformedCodeWithoutCallingRepository(code: String) async {
        let repository = MockAuthRepository()
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.verifyOTP(code, for: verification)

        #expect(state == .failed(.invalidVerificationCode))
        #expect(repository.verifiedCodes.isEmpty)
    }

    @Test func verifyOTPPassesThroughRepositoryAuthError() async {
        let repository = MockAuthRepository(verifyOTPResult: .failure(AuthError.verificationExpired))
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.verifyOTP("123456", for: verification)

        #expect(state == .failed(.verificationExpired))
    }

    @Test func verifyOTPMapsNonAuthErrorsToUnknown() async {
        let repository = MockAuthRepository(verifyOTPResult: .failure(UnexpectedError()))
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.verifyOTP("123456", for: verification)

        #expect(state == .failed(.unknown))
    }

    // MARK: - Observe session

    @Test func observeAuthStateMapsSessionsToStates() async {
        let repository = MockAuthRepository(sessionUpdates: [nil, session, nil])
        let sut = AuthUseCaseImpl(repository: repository)

        var states: [AuthState] = []
        for await state in sut.observeAuthState() {
            states.append(state)
        }

        #expect(states == [.unauthenticated, .authenticated(session), .unauthenticated])
    }

    @Test(.timeLimit(.minutes(1)))
    func cancellingObservationEndsRepositoryStream() async {
        let repository = MockAuthRepository(sessionUpdates: [nil], keepsSessionStreamOpen: true)
        let sut = AuthUseCaseImpl(repository: repository)
        var terminations = repository.sessionStreamTerminations.makeAsyncIterator()

        let observer = Task {
            for await _ in sut.observeAuthState() {}
        }
        observer.cancel()

        // Without the cancellation reaching the repository's stream, this would wait until the time limit.
        let terminated: Void? = await terminations.next()
        #expect(terminated != nil)
    }

    // MARK: - Sign out

    @Test func signOutReturnsUnauthenticated() async {
        let repository = MockAuthRepository()
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.signOut()

        #expect(state == .unauthenticated)
        #expect(repository.signOutCallCount == 1)
    }

    @Test func signOutFailureReturnsFailedState() async {
        let repository = MockAuthRepository(signOutError: AuthError.networkUnavailable)
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.signOut()

        #expect(state == .failed(.networkUnavailable))
    }

    @Test func signOutMapsNonAuthErrorsToUnknown() async {
        let repository = MockAuthRepository(signOutError: UnexpectedError())
        let sut = AuthUseCaseImpl(repository: repository)

        let state = await sut.signOut()

        #expect(state == .failed(.unknown))
    }
}

private struct UnexpectedError: Error {}

private final class MockAuthRepository: AuthRepository {
    private let requestOTPResult: Result<OTPVerificationEntity, any Error>
    private let verifyOTPResult: Result<AuthSessionEntity, any Error>
    private let signOutError: (any Error)?
    private let sessionUpdates: [AuthSessionEntity?]
    private let keepsSessionStreamOpen: Bool
    private let sessionStreamTerminated: AsyncStream<Void>.Continuation

    /// Yields once each time a stream returned by `observeSession()` terminates.
    let sessionStreamTerminations: AsyncStream<Void>

    private(set) var requestedPhoneNumbers: [String] = []
    private(set) var verifiedCodes: [String] = []
    private(set) var signOutCallCount = 0

    init(
        requestOTPResult: Result<OTPVerificationEntity, any Error> = .failure(UnexpectedError()),
        verifyOTPResult: Result<AuthSessionEntity, any Error> = .failure(UnexpectedError()),
        signOutError: (any Error)? = nil,
        sessionUpdates: [AuthSessionEntity?] = [],
        keepsSessionStreamOpen: Bool = false
    ) {
        self.requestOTPResult = requestOTPResult
        self.verifyOTPResult = verifyOTPResult
        self.signOutError = signOutError
        self.sessionUpdates = sessionUpdates
        self.keepsSessionStreamOpen = keepsSessionStreamOpen
        let (terminations, terminated) = AsyncStream<Void>.makeStream()
        self.sessionStreamTerminations = terminations
        self.sessionStreamTerminated = terminated
    }

    func requestOTP(for phoneNumber: String) async throws -> OTPVerificationEntity {
        requestedPhoneNumbers.append(phoneNumber)
        return try requestOTPResult.get()
    }

    func verifyOTP(_ code: String, for verification: OTPVerificationEntity) async throws -> AuthSessionEntity {
        verifiedCodes.append(code)
        return try verifyOTPResult.get()
    }

    func observeSession() -> AsyncStream<AuthSessionEntity?> {
        let (stream, continuation) = AsyncStream<AuthSessionEntity?>.makeStream()
        let terminated = sessionStreamTerminated
        continuation.onTermination = { _ in
            terminated.yield()
        }
        sessionUpdates.forEach { continuation.yield($0) }
        if !keepsSessionStreamOpen {
            continuation.finish()
        }
        return stream
    }

    func signOut() async throws {
        signOutCallCount += 1
        if let signOutError {
            throw signOutError
        }
    }
}
