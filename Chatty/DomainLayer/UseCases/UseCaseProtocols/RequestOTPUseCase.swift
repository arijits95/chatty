//
//  RequestOTPUseCase.swift
//  Chatty
//
//  Created by Claude on 29/11/26.
//

import Foundation

protocol RequestOTPUseCase {
    func requestOTP(for phoneNumber: String) async -> AuthState
}
