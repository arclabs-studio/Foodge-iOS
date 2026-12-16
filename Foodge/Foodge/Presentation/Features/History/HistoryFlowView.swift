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
    /// Read for the seal, the stamp and whether the case file is owned (D165, D193); its sheet is
    /// the one the locked row opens (D176).
    let foodgePlus: FoodgePlusViewModel
    /// Read for the standing row and a filed case's milestone stamp (D194, D195). The Today flow
    /// reloads it after each verdict; this flow reads it again whenever its own `.task` runs — at
    /// least once, when History first appears — so a read that failed at launch is retried here.
    let standing: CourtStandingViewModel

    @State private var isShowingFoodgePlus = false

    var body: some View {
        NavigationStack(path: $vm.path) {
            HistoryListView(vm: vm, foodgePlus: foodgePlus, standing: standing) {
                isShowingFoodgePlus = true
            }
            .navigationDestination(for: HistoryRoute.self) { route in
                switch route {
                case let .caseDetail(savedCase):
                    CaseDetailView(
                        savedCase: savedCase,
                        bribeTier: savedCase.latestRevision.flatMap(foodgePlus.bribeTier(for:)),
                        milestone: savedCase.latestRevision.flatMap(standing.milestone(for:))
                    )
                }
            }
        }
        // A relay only: the window lives in the view model and Domain. `initial` so the first
        // load is already windowed for the right tier, and any change in ownership re-applies the
        // window to the cases already fetched, with no re-read. A refund reaches `ownsPlus` only
        // at the next launch unless StoreKit reports it sooner (D190).
        .onChange(of: foodgePlus.ownsPlus, initial: true) { _, owned in
            vm.setCaseFileOwned(owned)
        }
        .task { await standing.load() }
        .sheet(isPresented: $isShowingFoodgePlus) {
            FoodgePlusSheet(vm: foodgePlus)
        }
    }
}

#if DEBUG
    #Preview(traits: .sampleData) {
        @Previewable @State var standing = PreviewDependencies.historyPopulated.makeCourtStandingViewModel()

        HistoryFlowView(
            vm: PreviewDependencies.historyPopulated.makeHistoryViewModel(),
            foodgePlus: PreviewDependencies.foodgePlus().makeFoodgePlusViewModel(),
            standing: standing
        )
        .task { await standing.load() }
    }
#endif
