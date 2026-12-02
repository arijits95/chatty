//
//  View+DismissKeyboardOnTap.swift
//  Chatty
//
//  Created by Claude on 02/12/26.
//

import SwiftUI
import UIKit

extension View {
    /// Closes the keyboard when the user taps anywhere outside a text field, including empty space.
    /// Every screen applies it to its root view (see CLAUDE.md).
    ///
    /// Controls inside keep working: a tap on a button or a text field goes to that control.
    func dismissesKeyboardOnTap() -> some View {
        contentShape(.rect)
            .onTapGesture {
                // SwiftUI can only drop focus through a screen's own `FocusState`, so ask UIKit
                // to end editing in whichever field has it.
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
    }
}
