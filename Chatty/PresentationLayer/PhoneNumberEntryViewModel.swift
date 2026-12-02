//
//  PhoneNumberEntryViewModel.swift
//  Chatty
//
//  Created by Claude on 01/12/26.
//

import Foundation
import Observation

protocol PhoneNumberEntryViewModel: AnyObject, Observable {
    /// The countries the country code picker offers.
    var countries: [CountryCallingCode] { get }
    var selectedCountry: CountryCallingCode { get set }
    /// The number as typed, without the country code.
    var phoneNumber: String { get set }
    var state: PhoneNumberEntryState { get }
    /// `false` while the phone number is blank or a request is in flight.
    var canRequestOTP: Bool { get }

    func requestOTP() async
}

enum PhoneNumberEntryState: Equatable {
    case idle
    case loading
    case otpRequested(OTPVerificationEntity)
    case failed(String)
}

@Observable
final class PhoneNumberEntryViewModelImpl: PhoneNumberEntryViewModel {

    let countries = CountryCallingCode.supported

    var selectedCountry: CountryCallingCode {
        didSet { clearOutcome() }
    }

    var phoneNumber = "" {
        didSet { clearOutcome() }
    }

    private(set) var state: PhoneNumberEntryState = .idle

    var canRequestOTP: Bool {
        !phoneNumber.allSatisfy(\.isWhitespace) && state != .loading
    }

    @ObservationIgnored private let requestOTPUseCase: any RequestOTPUseCase

    /// - Parameter regionCode: The phone's region, which picks the starting country code.
    init(requestOTPUseCase: any RequestOTPUseCase, regionCode: String? = Locale.current.region?.identifier) {
        self.requestOTPUseCase = requestOTPUseCase
        selectedCountry = CountryCallingCode.defaultCountry(forRegion: regionCode)
    }

    func requestOTP() async {
        guard canRequestOTP else {
            return
        }
        state = .loading
        // The use case validates the number, so it gets the text as typed. A number that starts with `+`
        // (for example from autofill) carries its own country code, and the selected region is ignored.
        let result = await requestOTPUseCase.requestOTP(for: phoneNumber, regionCode: selectedCountry.regionCode)
        state = Self.entryState(for: result)
    }

    // MARK: - Helpers

    /// Clears an error or confirmation, because it described the number before this change.
    private func clearOutcome() {
        switch state {
        case .failed, .otpRequested:
            state = .idle
        case .idle, .loading:
            break
        }
    }

    private static func entryState(for result: AuthState) -> PhoneNumberEntryState {
        switch result {
        case .otpRequested(let verification):
            return .otpRequested(verification)
        case .failed(.cancelled):
            return .idle
        case .failed(let error):
            return .failed(message(for: error))
        case .unauthenticated, .authenticated:
            // `requestOTP` only returns `.otpRequested` or `.failed` (see `AuthState`).
            return .failed(message(for: .unknown))
        }
    }

    private static func message(for error: AuthError) -> String {
        switch error {
        case .invalidPhoneNumber:
            return L10n.PhoneNumberEntry.invalidMobileNumber
        case .tooManyRequests:
            return L10n.PhoneNumberEntry.tooManyRequests
        case .networkUnavailable:
            return L10n.PhoneNumberEntry.offline
        case .invalidVerificationCode, .verificationExpired, .cancelled, .unknown:
            return L10n.PhoneNumberEntry.sendFailed
        }
    }
}
