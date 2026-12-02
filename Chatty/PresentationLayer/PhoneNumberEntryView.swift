//
//  PhoneNumberEntryView.swift
//  Chatty
//
//  Created by Claude on 01/12/26.
//

import SwiftUI

struct PhoneNumberEntryView<ViewModel: PhoneNumberEntryViewModel>: View {

    @State private var viewModel: ViewModel
    @State private var requestTask: Task<Void, Never>?
    @FocusState private var isPhoneNumberFocused: Bool

    init(viewModel: ViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(L10n.PhoneNumberEntry.instructions)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier(AccessibilityID.PhoneNumberEntry.instructions)

                    VStack(alignment: .leading, spacing: 8) {
                        phoneNumberInput
                        statusText
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.immediately)
            // The primary action stays at the bottom and rides above the keyboard.
            .safeAreaInset(edge: .bottom) {
                requestOTPButton
                    .padding()
                    .background(.background)
            }
            .navigationTitle(L10n.PhoneNumberEntry.title)
        }
        .dismissesKeyboardOnTap()
        .onAppear {
            isPhoneNumberFocused = true
        }
        .onDisappear {
            requestTask?.cancel()
        }
        .onChange(of: viewModel.state) { _, newState in
            announce(newState)
        }
    }

    // MARK: - Input

    private var phoneNumberInput: some View {
        HStack(spacing: 8) {
            countryCodePicker
            TextField(text: $viewModel.phoneNumber) {
                Text(L10n.PhoneNumberEntry.phoneNumberField)
            }
            .keyboardType(.phonePad)
            .textContentType(.telephoneNumber)
            .focused($isPhoneNumberFocused)
            .accessibilityIdentifier(AccessibilityID.PhoneNumberEntry.phoneNumberField)
            .padding()
            .frame(maxHeight: .infinity)
            .background(.fill.tertiary, in: .rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
            .onTapGesture {
                isPhoneNumberFocused = true
            }
        }
        // Both boxes take the taller one's height.
        .fixedSize(horizontal: false, vertical: true)
        .disabled(viewModel.state == .loading)
    }

    private var countryCodePicker: some View {
        let selected = viewModel.selectedCountry
        return Menu {
            Picker(selection: $viewModel.selectedCountry) {
                ForEach(viewModel.countries) { country in
                    Text(L10n.PhoneNumberEntry.countryOption(flag: country.flag, name: country.name, callingCode: country.callingCode))
                        // Menu items become UIKit menu items, which drop accessibility identifiers,
                        // so UI tests find an option by this label instead.
                        .accessibilityLabel(L10n.PhoneNumberEntry.countryAccessibilityValue(name: country.name, callingCode: country.callingCode))
                        .tag(country)
                }
            } label: {
                Text(L10n.PhoneNumberEntry.countryCode)
            }
        } label: {
            HStack(spacing: 4) {
                Text(verbatim: selected.flag)
                Text(L10n.PhoneNumberEntry.callingCode(selected.callingCode))
                Image(systemName: "chevron.down")
                    .font(.caption)
            }
            .padding()
            .frame(maxHeight: .infinity)
            .background(.fill.tertiary, in: .rect(cornerRadius: 12))
        }
        .fixedSize(horizontal: true, vertical: false)
        // The menu is one VoiceOver element that reads this label and value, not the flag and chevron inside it.
        .accessibilityLabel(L10n.PhoneNumberEntry.countryCode)
        .accessibilityValue(L10n.PhoneNumberEntry.countryAccessibilityValue(name: selected.name, callingCode: selected.callingCode))
        .accessibilityIdentifier(AccessibilityID.PhoneNumberEntry.countryCodePicker)
    }

    // MARK: - Status

    /// A `Label` is one VoiceOver element that reads only its text, so the icon isn't announced.
    @ViewBuilder
    private var statusText: some View {
        switch viewModel.state {
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.circle.fill")
                .font(.footnote)
                .foregroundStyle(.red)
                .accessibilityIdentifier(AccessibilityID.PhoneNumberEntry.errorMessage)
        case .otpRequested(let verification):
            // TODO(#6): Open the OTP verification screen instead.
            Label(L10n.PhoneNumberEntry.codeSent(to: verification.phoneNumber), systemImage: "checkmark.circle.fill")
                .font(.footnote)
                .foregroundStyle(.green)
                .accessibilityIdentifier(AccessibilityID.PhoneNumberEntry.codeSentMessage)
        case .idle, .loading:
            EmptyView()
        }
    }

    /// The status appears below the field, which VoiceOver may not be on, so it's read out as well.
    private func announce(_ state: PhoneNumberEntryState) {
        switch state {
        case .failed(let message):
            AccessibilityNotification.Announcement(message).post()
        case .otpRequested(let verification):
            AccessibilityNotification.Announcement(L10n.PhoneNumberEntry.codeSent(to: verification.phoneNumber)).post()
        case .idle, .loading:
            break
        }
    }

    // MARK: - Action

    private var requestOTPButton: some View {
        Button {
            requestTask = Task {
                await viewModel.requestOTP()
            }
        } label: {
            HStack(spacing: 8) {
                if viewModel.state == .loading {
                    ProgressView()
                        .accessibilityHidden(true)
                    Text(L10n.PhoneNumberEntry.sendingCode)
                } else {
                    Text(L10n.PhoneNumberEntry.sendCode)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!viewModel.canRequestOTP)
        .accessibilityIdentifier(AccessibilityID.PhoneNumberEntry.sendCodeButton)
    }
}

#Preview("Sends code") {
    PhoneNumberEntryView(viewModel: PhoneNumberEntryViewModelImpl(
        requestOTPUseCase: PreviewRequestOTPUseCase(error: nil)
    ))
}

#Preview("Request fails") {
    PhoneNumberEntryView(viewModel: PhoneNumberEntryViewModelImpl(
        requestOTPUseCase: PreviewRequestOTPUseCase(error: .networkUnavailable)
    ))
}

/// Answers after a short delay, so the preview shows the loading state.
private struct PreviewRequestOTPUseCase: RequestOTPUseCase {
    let error: AuthError?

    func requestOTP(for phoneNumber: String, regionCode: String) async -> AuthState {
        try? await Task.sleep(for: .seconds(1))
        if let error {
            return .failed(error)
        }
        return .otpRequested(OTPVerificationEntity(verificationId: "preview-verification", phoneNumber: phoneNumber))
    }
}
