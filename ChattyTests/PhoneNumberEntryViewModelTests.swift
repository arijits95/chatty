//
//  PhoneNumberEntryViewModelTests.swift
//  ChattyTests
//
//  Created by Claude on 01/12/26.
//

internal import Foundation
import Testing
@testable import Chatty

@MainActor
struct PhoneNumberEntryViewModelTests {
    private let nationalNumber = "88888 88888"
    private let verification = OTPVerificationEntity(verificationId: "verification-1", phoneNumber: "+918888888888")

    // MARK: - Country code

    @Test(arguments: ["IN", "US", nil] as [String?])
    func countryCodeStartsAtPhoneRegionOrIndia(regionCode: String?) {
        let sut = makeSUT(regionCode: regionCode)

        // India is the only country offered so far, so every region starts there.
        #expect(sut.selectedCountry == .india)
        #expect(sut.countries == [.india])
    }

    @Test func requestSendsTypedNumberWithSelectedCountryRegion() async {
        let useCase = MockRequestOTPUseCase(result: .otpRequested(verification))
        let sut = makeSUT(useCase: useCase)

        sut.selectedCountry = CountryCallingCode(regionCode: "GB", callingCode: "44")
        sut.phoneNumber = "07911 123456"
        await sut.requestOTP()

        #expect(useCase.requests.map(\.phoneNumber) == ["07911 123456"])
        #expect(useCase.requests.map(\.regionCode) == ["GB"])
    }

    @Test func selectingCountryAfterFailureClearsError() async {
        let sut = makeSUT(useCase: MockRequestOTPUseCase(result: .failed(.invalidPhoneNumber)))
        sut.phoneNumber = nationalNumber
        await sut.requestOTP()

        sut.selectedCountry = .india

        #expect(sut.state == .idle)
    }

    // MARK: - Empty input

    @Test(arguments: ["", "   ", "\n"])
    func blankPhoneNumberCannotBeSubmitted(input: String) async {
        let useCase = MockRequestOTPUseCase(result: .otpRequested(verification))
        let sut = makeSUT(useCase: useCase)

        sut.phoneNumber = input
        await sut.requestOTP()

        #expect(sut.canRequestOTP == false)
        #expect(useCase.requests.isEmpty)
        #expect(sut.state == .idle)
    }

    @Test func enteringPhoneNumberAllowsRequest() {
        let sut = makeSUT()
        #expect(sut.canRequestOTP == false)

        sut.phoneNumber = nationalNumber

        #expect(sut.canRequestOTP == true)
    }

    // MARK: - Loading

    @Test(.timeLimit(.minutes(1)))
    func requestInFlightShowsLoadingAndIgnoresRepeatTaps() async {
        let useCase = MockRequestOTPUseCase(result: .otpRequested(verification), waitsToFinish: true)
        let sut = makeSUT(useCase: useCase)
        var requestsStarted = useCase.requestsStarted.makeAsyncIterator()
        sut.phoneNumber = nationalNumber

        let request = Task { await sut.requestOTP() }
        _ = await requestsStarted.next()

        #expect(sut.state == .loading)
        #expect(sut.canRequestOTP == false)

        await sut.requestOTP()
        #expect(useCase.requests.count == 1)

        useCase.finishRequest()
        await request.value

        #expect(sut.state == .otpRequested(verification))
        #expect(sut.canRequestOTP == true)
    }

    // MARK: - Success

    @Test func successShowsOTPRequested() async {
        let useCase = MockRequestOTPUseCase(result: .otpRequested(verification))
        let sut = makeSUT(useCase: useCase)

        sut.phoneNumber = nationalNumber
        await sut.requestOTP()

        #expect(sut.state == .otpRequested(verification))
        #expect(useCase.requests.map(\.phoneNumber) == [nationalNumber])
        #expect(useCase.requests.map(\.regionCode) == ["IN"])
    }

    // MARK: - Failure

    @Test(arguments: [AuthError.invalidPhoneNumber, .tooManyRequests, .networkUnavailable, .unknown, .verificationExpired])
    func failureShowsMessage(error: AuthError) async {
        let expectedMessage: String = switch error {
        case .invalidPhoneNumber: L10n.PhoneNumberEntry.invalidMobileNumber
        case .tooManyRequests: L10n.PhoneNumberEntry.tooManyRequests
        case .networkUnavailable: L10n.PhoneNumberEntry.offline
        default: L10n.PhoneNumberEntry.sendFailed
        }
        let sut = makeSUT(useCase: MockRequestOTPUseCase(result: .failed(error)))

        sut.phoneNumber = nationalNumber
        await sut.requestOTP()

        #expect(sut.state == .failed(expectedMessage))
        #expect(sut.canRequestOTP == true)
    }

    @Test func formatStringFillsInItsArgument() {
        #expect(L10n.PhoneNumberEntry.codeSent(to: "+919876543210") == "Code sent to +919876543210.")
    }

    @Test func cancelledRequestReturnsToIdleWithoutError() async {
        let useCase = MockRequestOTPUseCase(result: .failed(.cancelled))
        let sut = makeSUT(useCase: useCase)

        sut.phoneNumber = nationalNumber
        await sut.requestOTP()

        #expect(useCase.requests.count == 1)
        #expect(sut.state == .idle)
    }

    @Test func editingPhoneNumberAfterFailureClearsError() async {
        let sut = makeSUT(useCase: MockRequestOTPUseCase(result: .failed(.invalidPhoneNumber)))
        sut.phoneNumber = "888"
        await sut.requestOTP()
        #expect(sut.state != .idle)

        sut.phoneNumber = "8888"

        #expect(sut.state == .idle)
    }

    // MARK: - Helpers

    private func makeSUT(
        useCase: MockRequestOTPUseCase? = nil,
        regionCode: String? = "IN"
    ) -> PhoneNumberEntryViewModelImpl {
        PhoneNumberEntryViewModelImpl(
            requestOTPUseCase: useCase ?? MockRequestOTPUseCase(result: .otpRequested(verification)),
            regionCode: regionCode
        )
    }
}

@MainActor
private final class MockRequestOTPUseCase: RequestOTPUseCase {
    private let result: AuthState
    private let waitsToFinish: Bool
    private var pendingRequest: CheckedContinuation<Void, Never>?
    private let requestStarted: AsyncStream<Void>.Continuation

    /// Yields once each time `requestOTP(for:regionCode:)` is called, before it waits (if `waitsToFinish`).
    let requestsStarted: AsyncStream<Void>
    private(set) var requests: [(phoneNumber: String, regionCode: String)] = []

    init(result: AuthState, waitsToFinish: Bool = false) {
        self.result = result
        self.waitsToFinish = waitsToFinish
        (requestsStarted, requestStarted) = AsyncStream<Void>.makeStream()
    }

    func requestOTP(for phoneNumber: String, regionCode: String) async -> AuthState {
        requests.append((phoneNumber, regionCode))
        requestStarted.yield()
        if waitsToFinish {
            await withCheckedContinuation { pendingRequest = $0 }
        }
        return result
    }

    /// Lets a request that `waitsToFinish` return its result.
    func finishRequest() {
        pendingRequest?.resume()
        pendingRequest = nil
    }
}
