//
//  FoodgePlusSheet.swift
//  Foodge
//
//  Created by ARC Labs Studio on 03/12/2026.
//

import SwiftUI

/// Foodge+: what it adds, the product from StoreKit, and Restore.
///
/// A `Form` on the system grouped background, like every data and settings screen (D148). Buying
/// shapes nothing about the dish or the rule (D138): the copy says so, and the features only add
/// to what the judge already does.
@MainActor
struct FoodgePlusSheet: View {
    @Bindable var vm: FoodgePlusViewModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                FoodgePlusFeaturesSection()
                FoodgePlusProductSection(vm: vm)
                Section {
                    RestorePurchasesRow(vm: vm)
                }
            }
            .navigationTitle(Text("Foodge+", comment: "Name of the one-time purchase that unlocks extra features (not a subscription)"))
            .toolbar {
                // No draft to lose, so `.close` rather than `.cancel`, as Settings does (D90).
                Button(role: .close) { dismiss() }
            }
        }
        .purchaseFailureAlert(isPresented: $vm.isShowingPurchaseFailure)
        .onDisappear { vm.clearRestoreResult() }
    }
}

#if DEBUG
    #Preview(traits: .sampleData) {
        FoodgePlusSheet(vm: PreviewDependencies.foodgePlus().makeFoodgePlusViewModel())
    }

    #Preview("Owned", traits: .sampleData) {
        @Previewable @State var vm = PreviewDependencies
            .foodgePlus(owned: true)
            .makeFoodgePlusViewModel()

        FoodgePlusSheet(vm: vm)
            .task { await vm.observe() }
    }

    #Preview("Restore failed", traits: .sampleData) {
        @Previewable @State var vm = PreviewDependencies
            .foodgePlus(restoreFailure: .restoreFailed)
            .makeFoodgePlusViewModel()

        FoodgePlusSheet(vm: vm)
            .task { await vm.restore() }
    }
#endif
