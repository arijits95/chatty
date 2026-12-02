//
//  AppRootView.swift
//  Chatty
//
//  Created by Claude on 01/12/26.
//

import SwiftUI

/// Shows the sign-in flow or the signed-in app, following the auth state.
/// The screens come from the caller, so this view doesn't need to know how they're built.
struct AppRootView<ViewModel: AppRootViewModel, SignedOutContent: View, SignedInContent: View>: View {

    @State private var viewModel: ViewModel
    private let signedOutContent: () -> SignedOutContent
    private let signedInContent: () -> SignedInContent

    init(
        viewModel: ViewModel,
        @ViewBuilder signedOut: @escaping () -> SignedOutContent,
        @ViewBuilder signedIn: @escaping () -> SignedInContent
    ) {
        _viewModel = State(initialValue: viewModel)
        signedOutContent = signedOut
        signedInContent = signedIn
    }

    var body: some View {
        Group {
            switch viewModel.route {
            case .resolving:
                ProgressView()
                    .accessibilityLabel(L10n.Common.loading)
                    .accessibilityIdentifier(AccessibilityID.AppRoot.loading)
            case .signedOut:
                signedOutContent()
            case .signedIn:
                signedInContent()
            }
        }
        .task {
            await viewModel.observeAuthState()
        }
    }
}
