//
//  HistoryFlowView.swift
//  Foodge
//
//  Created by ARC Labs Studio on 23/09/2026.
//

import SwiftUI

/// The History stack: the list of cases, then one case's detail.
///
/// One `NavigationStack` over a typed route, driven by the view model's path — the same shape
/// `TodayFlowView`/`OnboardingFlowView` use. There is no custom router here and never will be.
@MainActor
struct HistoryFlowView: View {
    @Bindable var vm: HistoryViewModel
    /// Read for the seal and the stamp only (D165).
    let foodgePlus: FoodgePlusViewModel

    var body: some View {
        NavigationStack(path: $vm.path) {
            HistoryListView(vm: vm, foodgePlus: foodgePlus)
                .navigationDestination(for: HistoryRoute.self) { route in
                    switch route {
                    case let .caseDetail(savedCase):
                        CaseDetailView(
                            savedCase: savedCase,
                            bribeTier: savedCase.latestRevision.flatMap(foodgePlus.bribeTier(for:))
                        )
                    }
                }
        }
    }
}

#if DEBUG
    #Preview(traits: .sampleData) {
        HistoryFlowView(
            vm: PreviewDependencies.historyPopulated.makeHistoryViewModel(),
            foodgePlus: PreviewDependencies.foodgePlus().makeFoodgePlusViewModel()
        )
    }
#endif
