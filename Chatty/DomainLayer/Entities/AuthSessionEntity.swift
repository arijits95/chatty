//
//  AuthSessionEntity.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

/// A signed-in user's session. Profile details (name, avatar) live in the profile, not here.
public struct AuthSessionEntity: Equatable {
    public var userId: String
    public var phoneNumber: String
}
