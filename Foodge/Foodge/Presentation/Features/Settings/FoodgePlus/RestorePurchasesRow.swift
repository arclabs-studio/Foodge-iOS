//
//  RestorePurchasesRow.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import Accessibility
import SwiftUI

/// The Restore button and what it found, as rows inside a caller's `Section`.
///
/// A cancel shows nothing (D178), and success says what the sync found rather than claiming
/// something was restored (D179). Shared by Settings and the Foodge+ sheet so both read the same.
@MainActor
struct RestorePurchasesRow: View {
    let vm: FoodgePlusViewModel
    /// Whether this row posts the VoiceOver announcement. Settings' row stays alive under an open
    /// Foodge+ sheet and watches the same state, so only the row on screen may speak.
    var announcesResult = true

    private var isRestoring: Bool {
        vm.restoreState == .restoring
    }

    var body: some View {
        Button {
            // A button's action is synchronous. The task inherits the main actor, and the view
            // model's own guard plus `.disabled` keep a second tap from starting another sync.
            Task { await vm.restore() }
        } label: {
            Label {
                Text("Restore purchases", comment: "Button: re-sync purchases with the App Store")
            } icon: {
                Image(systemName: "arrow.clockwise")
            }
                .labelStyle(.settingsIcon)
        }
        .disabled(isRestoring)
        .onChange(of: vm.restoreState) { _, newValue in
            // The result appears below the button with no navigation, so VoiceOver is told
            // (WCAG 4.1.3). Cancel has no message and posts nothing.
            guard announcesResult, let message = newValue.message else { return }
            AccessibilityNotification.Announcement(String(localized: message)).post()
        }

        if isRestoring {
            ProgressView()
                .accessibilityLabel(Text("Restoring…", comment: "VoiceOver: a Restore is in progress (D183)"))
        }

        if let message = vm.restoreState.message {
            Text(message)
                .foregroundStyle(.appBurgundyMuted)
        }
    }
}

#if DEBUG
    #Preview(traits: .sizeThatFitsLayout, .sampleData) {
        Form {
            Section {
                RestorePurchasesRow(vm: PreviewDependencies.foodgePlus().makeFoodgePlusViewModel())
            }
        }
    }
#endif
