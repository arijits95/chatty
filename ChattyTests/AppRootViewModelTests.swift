//
//  AppRootViewModelTests.swift
//  ChattyTests
//
//  Created by Claude on 01/12/26.
//

import Observation
import os
import Testing
@testable import Chatty

@MainActor
struct AppRootViewModelTests {
    @Test func routeIsResolvingUntilFirstAuthState() {
        let sut = AppRootViewModelImpl(observeAuthStateUseCase: MockObserveAuthStateUseCase(batches: []))

        #expect(sut.route == .resolving)
    }

    @Test(arguments: [
        ([AuthEvent.signedOut], AppRoute.signedOut),
        ([.signedIn], .signedIn),
        // Signing out returns to the sign-in flow.
        ([.signedOut, .signedIn, .signedOut], .signedOut),
        // States that only a single call returns are ignored.
        ([.signedIn, .failed], .signedIn)
    ])
    func routeFollowsAuthState(events: [AuthEvent], expectedRoute: AppRoute) async {
        let useCase = MockObserveAuthStateUseCase(batches: [events.map(\.authState)])
        let sut = AppRootViewModelImpl(observeAuthStateUseCase: useCase)

        await sut.observeAuthState()

        #expect(sut.route == expectedRoute)
    }

    @Test(arguments: [
        (AuthEvent.signedOut, false),
        (.signedIn, true)
    ])
    func onlyChangedRouteNotifiesObservers(nextEvent: AuthEvent, notifies: Bool) async {
        let useCase = MockObserveAuthStateUseCase(batches: [[.unauthenticated], [nextEvent.authState]])
        let sut = AppRootViewModelImpl(observeAuthStateUseCase: useCase)
        await sut.observeAuthState()

        let notified = OSAllocatedUnfairLock(initialState: false)
        withObservationTracking {
            _ = sut.route
        } onChange: {
            notified.withLock { $0 = true }
        }
        await sut.observeAuthState()

        #expect(notified.withLock { $0 } == notifies)
    }
}

/// Auth states as test arguments. Arguments are built off the main actor, where `AuthSessionEntity` can't be.
enum AuthEvent: Sendable {
    case signedOut
    case signedIn
    case failed
}

@MainActor
private extension AuthEvent {
    var authState: AuthState {
        switch self {
        case .signedOut:
            return .unauthenticated
        case .signedIn:
            return .authenticated(AuthSessionEntity(userId: "user-1", phoneNumber: "+918888888888"))
        case .failed:
            return .failed(.unknown)
        }
    }
}

@MainActor
private final class MockObserveAuthStateUseCase: ObserveAuthStateUseCase {
    private var batches: [[AuthState]]

    /// Each call to `observeAuthState()` emits the next batch, then finishes.
    init(batches: [[AuthState]]) {
        self.batches = batches
    }

    func observeAuthState() -> AsyncStream<AuthState> {
        let (stream, continuation) = AsyncStream<AuthState>.makeStream()
        if !batches.isEmpty {
            batches.removeFirst().forEach { continuation.yield($0) }
        }
        continuation.finish()
        return stream
    }
}
