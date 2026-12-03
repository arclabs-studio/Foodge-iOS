//
//  FoodgePlusSection.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import SwiftUI

/// The Settings rows for Foodge+: open the sheet, and Restore.
///
/// Restore sits here as well as in the sheet so it can be found without opening a purchase screen.
/// The caller leaves the whole section out when purchases are not offered (D177).
@MainActor
struct FoodgePlusSection: View {
    let vm: FoodgePlusViewModel

    @State private var isShowingSheet = false

    var body: some View {
        Section {
            Button {
                isShowingSheet = true
            } label: {
                LabeledContent {
                    if vm.ownsPlus {
                        Text("Owned", comment: "Settings: Foodge+, a one-time purchase, is owned (not a subscription)")
                            .foregroundStyle(.appBurgundyMuted)
                    }
                } label: {
                    Label {
                        Text("Foodge+", comment: "Name of the one-time purchase that unlocks extra features (not a subscription)")
                    } icon: {
                        Image(systemName: "sparkles")
                    }
                        .labelStyle(.settingsIcon)
                }
            }
            RestorePurchasesRow(vm: vm, announcesResult: !isShowingSheet)
        }
        .sheet(isPresented: $isShowingSheet) {
            FoodgePlusSheet(vm: vm)
        }
    }
}

#if DEBUG
    #Preview(traits: .sizeThatFitsLayout, .sampleData) {
        Form {
            FoodgePlusSection(vm: PreviewDependencies.foodgePlus().makeFoodgePlusViewModel())
        }
    }

    #Preview("Owned", traits: .sizeThatFitsLayout, .sampleData) {
        @Previewable @State var vm = PreviewDependencies
            .foodgePlus(owned: true)
            .makeFoodgePlusViewModel()

        Form {
            FoodgePlusSection(vm: vm)
        }
        .task { await vm.observe() }
    }
#endif
