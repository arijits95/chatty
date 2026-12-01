//
//  SignOutUseCase.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

protocol SignOutUseCase {
    func signOut() async -> AuthState
}
