//
//  AppRootViewModel.swift
//  Chatty
//
//  Created by Claude on 01/12/26.
//

import Foundation
import Observation

protocol AppRootViewModel: AnyObject, Observable {
    var route: AppRoute { get }

    /// Follows the auth state until the calling task is cancelled.
    func observeAuthState() async
}

enum AppRoute: Equatable {
    /// The first auth state hasn't arrived yet.
    case resolving
    case signedOut
    case signedIn
}

@Observable
final class AppRootViewModelImpl: AppRootViewModel {

    private(set) var route: AppRoute = .resolving

    @ObservationIgnored private let observeAuthStateUseCase: any ObserveAuthStateUseCase

    init(observeAuthStateUseCase: any ObserveAuthStateUseCase) {
        self.observeAuthStateUseCase = observeAuthStateUseCase
    }

    func observeAuthState() async {
        for await authState in observeAuthStateUseCase.observeAuthState() {
            switch authState {
            case .unauthenticated:
                show(.signedOut)
            case .authenticated:
                show(.signedIn)
            case .otpRequested, .failed:
                // `observeAuthState` only emits signed-in or signed-out states (see `AuthState`).
                continue
            }
        }
    }

    /// Every assignment re-renders the root, which rebuilds the current screen,
    /// so a repeated auth state (such as a token refresh) must not assign.
    private func show(_ newRoute: AppRoute) {
        if route != newRoute {
            route = newRoute
        }
    }
}
