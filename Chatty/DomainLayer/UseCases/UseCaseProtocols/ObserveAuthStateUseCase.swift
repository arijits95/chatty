//
//  ObserveAuthStateUseCase.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

protocol ObserveAuthStateUseCase {
    func observeAuthState() -> AsyncStream<AuthState>
}
