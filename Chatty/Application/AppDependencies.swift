//
//  AppDependencies.swift
//  Chatty
//
//  Created by Codex on 16/05/26.
//

import Foundation

@MainActor
final class AppDependencies {
    let configuration: AppConfiguration
    let chatRepository: ChatRepository
    let authRepository: AuthRepository
    /// Shared, so libphonenumber's metadata is loaded only once.
    let phoneNumberValidator: PhoneNumberValidator

    init(configuration: AppConfiguration = .current) {
        self.configuration = configuration
        self.chatRepository = Self.makeChatRepository(for: configuration)
        self.authRepository = Self.makeAuthRepository(for: configuration)

        let phoneNumberValidator = PhoneNumberKitValidator()
        self.phoneNumberValidator = phoneNumberValidator
        // Loads libphonenumber's metadata in the background at launch, so the first Send Code tap
        // doesn't wait for it. The task finishes on its own once the metadata is in.
        Task {
            await phoneNumberValidator.preload()
        }
    }

    func makeAppRootViewModel() -> AppRootViewModelImpl {
        AppRootViewModelImpl(observeAuthStateUseCase: makeAuthUseCase())
    }

    func makePhoneNumberEntryViewModel() -> PhoneNumberEntryViewModelImpl {
        PhoneNumberEntryViewModelImpl(requestOTPUseCase: makeAuthUseCase())
    }

    func makeChatListViewModel() -> ChatListViewModelImpl {
        ChatListViewModelImpl(usecase: ChatsUseCaseImpl(repository: chatRepository))
    }

    private func makeAuthUseCase() -> AuthUseCaseImpl {
        AuthUseCaseImpl(repository: authRepository, phoneNumberValidator: phoneNumberValidator)
    }

    private static func makeChatRepository(for configuration: AppConfiguration) -> ChatRepository {
        switch configuration.backendKind {
        case .demo:
            return DemoChatRepository()
        case .firebase:
            return ChatRepositoryImpl()
        case .custom:
            return ChatRepositoryImpl()
        }
    }

    private static func makeAuthRepository(for configuration: AppConfiguration) -> AuthRepository {
        switch configuration.backendKind {
        case .demo:
            return DemoAuthRepository()
        case .firebase, .custom:
            // TODO(#5): Use the Firebase auth repository. Until it exists, every backend signs in with demo auth.
            return DemoAuthRepository()
        }
    }
}
