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
    private let cardDragBehavior = CardDragBehavior()
    private var isCardExiting = false
    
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
        // The card art is stretched to a true 5:7 playing card shape (some of the images are a bit narrower).
        cardImageView.contentMode = .scaleToFill
        cardImageView.isUserInteractionEnabled = true
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(didPanCard(_:)))
        panGesture.maximumNumberOfTouches = 1 // leaves the three-finger swipe for the settings
        cardImageView.addGestureRecognizer(panGesture)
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
        let cardSize = CardDimensions.size(fitting: UIScreen.main.bounds.size)
        cardImageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            cardImageView.widthAnchor.constraint(equalToConstant: cardSize.width),
            cardImageView.heightAnchor.constraint(equalToConstant: cardSize.height),
            cardImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            cardImageView.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
        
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
        cardImageView.layer.removeAllAnimations()
        cardImageView.transform = .identity
        isCardExiting = false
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
    
    /// The card follows the finger. Let go of it near the middle and it springs back; pull it out of the screen
    /// (or flick it away) and it slides out and disappears, so the card can be shown again.
    @objc private func didPanCard(_ pan: UIPanGestureRecognizer) {
        guard !isCardExiting else { return }
        let translation = pan.translation(in: view)
        
        switch pan.state {
        case .changed:
            cardImageView.transform = CGAffineTransform(translationX: translation.x, y: translation.y)
            if visibleCardFraction(translatedBy: translation) < 0.02 {
                // Dragged completely out of the screen.
                finishCardExit(translation: translation, velocity: pan.velocity(in: view))
            }
        case .ended, .cancelled:
            let velocity = pan.velocity(in: view)
            let fingerNearEdge = !view.bounds.insetBy(dx: 24, dy: 24).contains(pan.location(in: view))
            let outcome = cardDragBehavior.outcome(visibleFraction: visibleCardFraction(translatedBy: translation),
                                                   translation: translation,
                                                   velocity: velocity,
                                                   fingerNearEdge: fingerNearEdge)
            switch outcome {
            case .exit:
                finishCardExit(translation: translation, velocity: velocity)
            case .snapBack:
                UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.75, initialSpringVelocity: 0,
                               options: [.allowUserInteraction]) {
                    self.cardImageView.transform = .identity
                }
            }
        default:
            break
        }
    }
    
    /// Where the visible card is on screen after being dragged by `translation`.
    private func cardRect(translatedBy translation: CGPoint) -> CGRect? {
        guard cardImageView.image != nil else { return nil }
        let size = cardImageView.bounds.size
        return CGRect(x: cardImageView.center.x - size.width / 2 + translation.x,
                      y: cardImageView.center.y - size.height / 2 + translation.y,
                      width: size.width, height: size.height)
    }
    
    private func visibleCardFraction(translatedBy translation: CGPoint) -> CGFloat {
        guard let rect = cardRect(translatedBy: translation) else { return 1 }
        return cardDragBehavior.visibleFraction(of: rect, in: view.bounds)
    }
    
    /// Slides the card out the way it was moving, at the speed the finger had when it let go
    /// (a slow pull leaves slowly, a flick leaves fast), and only as far as needed to clear the screen.
    private func finishCardExit(translation: CGPoint, velocity: CGPoint) {
        isCardExiting = true
        let movingAway = translation.x * velocity.x + translation.y * velocity.y > 0
        let heading = (hypot(velocity.x, velocity.y) > 120 && movingAway) ? velocity : translation
        let length = hypot(heading.x, heading.y)
        let direction = length > 0 ? CGPoint(x: heading.x / length, y: heading.y / length) : CGPoint(x: 0, y: -1)
        
        let distance = distanceToClearScreen(translation: translation, direction: direction)
        let releaseSpeed = movingAway ? hypot(velocity.x, velocity.y) : 0
        let duration = TimeInterval(min(max(distance / max(releaseSpeed, 1), 0.08), 1.0))
        
        UIView.animate(withDuration: duration, delay: 0, options: [.curveLinear], animations: {
            self.cardImageView.transform = CGAffineTransform(translationX: translation.x + direction.x * distance,
                                                             y: translation.y + direction.y * distance)
        }, completion: { _ in
            self.isCardExiting = false
            self.didSwipeCardImageView()
        })
    }
    
    /// How far the card still has to travel along `direction` until it is completely off the screen.
    private func distanceToClearScreen(translation: CGPoint, direction: CGPoint) -> CGFloat {
        guard let rect = cardRect(translatedBy: translation) else { return max(view.bounds.width, view.bounds.height) }
        let screen = view.bounds
        var candidates: [CGFloat] = []
        if direction.x > 0.001 { candidates.append((screen.maxX - rect.minX) / direction.x) }
        if direction.x < -0.001 { candidates.append((screen.minX - rect.maxX) / direction.x) }
        if direction.y > 0.001 { candidates.append((screen.maxY - rect.minY) / direction.y) }
        if direction.y < -0.001 { candidates.append((screen.minY - rect.maxY) / direction.y) }
        // The card is clear as soon as it has left along either axis.
        return max(candidates.min() ?? 0, 0) + 2
    }
    
    @objc func didSwipeCardImageView() {
        cardImageView.transform = .identity
        cardImageView.image = nil
        view.sendSubviewToBack(cardImageView)
        fakeStatusBar.isHidden = false
    }
}
