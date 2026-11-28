//
//  RootCoordinator.swift
//  CardAppearance
//
//  Created by Omar Bassyouni on 8/27/20.
//  Copyright © 2020 Omar Bassyouni. All rights reserved.
//

import RxSwift
import Foundation

final class RootCoordinator: Coordinator {
    let router: Router
    
    init(router: Router) {
        self.router = router
    }
    
    /// The app opens straight into the home screen. A three-finger swipe up opens the settings.
    func present(animated: Bool) {
        showHomeScreen(animated: false)
    }
    
    private func showHomeScreen(animated: Bool) {
        let secondsUseCase = CreateSecondsTimerUseCase(scheduler: MainScheduler.instance)
        let viewModel = MagicViewModel(secondsUseCase: secondsUseCase)
        let viewController = MagicViewController(viewModel: viewModel,
                                                 statusBarStyle: .ios27,
                                                 homeScreenImage: HomeScreenImageStore.load())
        viewController.onOpenSettings = { [weak self] in
            self?.showSettings()
        }
        router.present(viewController, animated: animated)
    }
    
    private func showSettings() {
        router.present(MagicScreenTypeViewController(delegate: self), animated: false)
    }
}

extension RootCoordinator: MagicScreenTypeViewControllerDelegate {
    func didChooseHomeScreen() {
        showHomeScreen(animated: false)
    }
}
