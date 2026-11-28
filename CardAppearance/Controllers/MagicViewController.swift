//
//  ViewController.swift
//  CardAppearance
//
//  Created by Omar Bassyouni on 5/14/20.
//  Copyright © 2020 Omar Bassyouni. All rights reserved.
//

import UIKit
import RxCocoa
import RxSwift

class MagicViewController: UIViewController {
    
    // MARK: - UI Variables
    private let topLeadingButton = UIButton()
    private let topTrailingButton = UIButton()
    private let bottomLeadingButton = UIButton()
    private let bottomTrailingButton = UIButton()
    
    private let fakeStatusBar: StatusBarView
    private var statusBarHeightConstraint: NSLayoutConstraint?
    private let backgroundView: UIView?
    private let cardImageView = UIImageView()
    
    // MARK: - Variables
    private let viewModel: MagicViewModelInterface
    private let bag = DisposeBag()
    
    /// Called when the user swipes up with three fingers.
    var onOpenSettings: (() -> Void)?
    
    override var prefersStatusBarHidden: Bool {
        return true
    }
    
    // MARK: - Initializers
    init(viewModel: MagicViewModelInterface,
         statusBarStyle: StatusBarView.Style = .classic,
         homeScreenImage: UIImage? = nil) {
        self.viewModel = viewModel
        self.fakeStatusBar = StatusBarView(style: statusBarStyle)
        self.backgroundView = homeScreenImage.map { HomeScreenBackgroundView(image: $0) }
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
        setupConstraints()
        setupBindings()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateStatusBarHeight()
    }
    
    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        updateStatusBarHeight()
    }
    
    private func updateStatusBarHeight() {
        // The real status bar is hidden, so the fake one takes the height of the top safe area
        // (notch / Dynamic Island), with a minimum for devices that have none.
        statusBarHeightConstraint?.constant = max(view.safeAreaInsets.top, 20)
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = true
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        UIApplication.shared.isIdleTimerDisabled = false
    }
    
    // MARK: - Initialization
    private func setupViews() {
        view.backgroundColor = .black
        if let backgroundView = backgroundView {
            view.addSubview(backgroundView)
            backgroundView.fillSuperview()
        }
        view.addSubviews(cardImageView, topLeadingButton, topTrailingButton, bottomLeadingButton, bottomTrailingButton)
        view.addSubview(fakeStatusBar)
        setupTimeLabel()
        setupCardImageView()
        addTapActionsForQuadrants()
        setupSettingsGesture()
    }
    
    private func setupTimeLabel() {
        fakeStatusBar.timeLabel.text = String(format: "%02d:%02d:10", viewModel.currentTimeHours, viewModel.currentTimeMinutes)
    }
    
    private func setupCardImageView() {
        cardImageView.contentMode = .scaleAspectFit
        cardImageView.isUserInteractionEnabled = true
        let leftSwipeGesture = UISwipeGestureRecognizer(target: self, action: #selector(didSwipeCardImageView))
        let rightSwipeGesture = UISwipeGestureRecognizer(target: self, action: #selector(didSwipeCardImageView))
        leftSwipeGesture.direction = .left
        rightSwipeGesture.direction = .right
        cardImageView.addGestureRecognizer(leftSwipeGesture)
        cardImageView.addGestureRecognizer(rightSwipeGesture)
    }
    
    private func setupSettingsGesture() {
        let swipe = UISwipeGestureRecognizer(target: self, action: #selector(didSwipeUpWithThreeFingers))
        swipe.direction = .up
        swipe.numberOfTouchesRequired = 3
        view.addGestureRecognizer(swipe)
    }
    
    private func addTapActionsForQuadrants() {
        topLeadingButton.addTarget(self, action: #selector(didTapTopLeadingQuadrant), for: .touchUpInside)
        topTrailingButton.addTarget(self, action: #selector(didTapTopTrailingQuadrant), for: .touchUpInside)
        bottomLeadingButton.addTarget(self, action: #selector(didTapBottomLeadingQuadrant), for: .touchUpInside)
        bottomTrailingButton.addTarget(self, action: #selector(didTapBottomTrailingQuadrant), for: .touchUpInside)
    }
    
    private func setupConstraints() {
        cardImageView.fillSuperview(padding: .init(top: 71, left: 0, bottom: 71, right: 0))
        
        topLeadingButton.equalWidthAndHeight(to: view, multiplier: 0.5)
        topTrailingButton.equalWidthAndHeight(to: view, multiplier: 0.5)
        bottomLeadingButton.equalWidthAndHeight(to: view, multiplier: 0.5)
        bottomTrailingButton.equalWidthAndHeight(to: view, multiplier: 0.5)
        
        topLeadingButton.anchor(top: view.topAnchor, leading: view.leadingAnchor)
        topTrailingButton.anchor(top: view.topAnchor, trailing: view.trailingAnchor)
        bottomLeadingButton.anchor(leading: view.leadingAnchor, bottom: view.bottomAnchor)
        bottomTrailingButton.anchor(bottom: view.bottomAnchor, trailing: view.trailingAnchor)
    
        fakeStatusBar.anchor(top: view.topAnchor, leading: view.leadingAnchor, trailing: view.trailingAnchor)
        let heightConstraint = fakeStatusBar.heightAnchor.constraint(equalToConstant: 54)
        heightConstraint.isActive = true
        statusBarHeightConstraint = heightConstraint
    }
    
    private func setupBindings() {
        viewModel.showCardObservable
            .observeOn(MainScheduler.instance)
            .subscribe(onNext: { [weak self] (cardType) in
                self?.showCard(ofType: cardType)
            }).disposed(by: bag)
        
        
        viewModel.secondsTimeObservable
            .observeOn(MainScheduler.instance)
            .map { [weak self] in
                guard let self = self else { return "\($0)" }
                let fakeTime = String(format: "%02d:%02d:%@", self.viewModel.currentTimeHours, self.viewModel.currentTimeMinutes, $0)
                return fakeTime
            }
            .bind(to: fakeStatusBar.timeLabel.rx.text)
            .disposed(by: bag)
    }
    
    func showCard(ofType card: CardType) {
        cardImageView.image = UIImage(named: card.imageName)
        view.bringSubviewToFront(cardImageView)
        if backgroundView == nil {
            fakeStatusBar.isHidden = true
        } else {
            // On the home screen look the card sits on the home screen, under the live status bar.
            view.bringSubviewToFront(fakeStatusBar)
        }
    }
    
    // MARK: - Actions
    @objc func didTapTopLeadingQuadrant() {
        viewModel.didTapTopLeadingQuadrant()
    }
    
    @objc func didTapTopTrailingQuadrant() {
        viewModel.didTapTopTrailingQuadrant()
    }
    
    @objc func didTapBottomLeadingQuadrant() {
        viewModel.didTapBottomLeadingQuadrant()
    }
    
    @objc func didTapBottomTrailingQuadrant() {
        viewModel.didTapBottomTrailingQuadrant()
    }
    
    @objc private func didSwipeUpWithThreeFingers() {
        onOpenSettings?()
    }
    
    @objc func didSwipeCardImageView() {
        cardImageView.image = nil
        view.sendSubviewToBack(cardImageView)
        fakeStatusBar.isHidden = false
    }
}
