//
//  MagicScreenTypeViewController.swift
//  CardAppearance
//
//  Created by Omar Bassyouni on 7/17/20.
//  Copyright © 2020 Omar Bassyouni. All rights reserved.
//

import UIKit
import PhotosUI

protocol MagicScreenTypeViewControllerDelegate: class {
    func didChooseHomeScreen()
}

/// Settings screen. Opened with a three-finger swipe up on the home screen.
final class MagicScreenTypeViewController: UIViewController {
    
    // MARK: - UI Variables
    let buttonsStackView = UIStackView()
    let titleLabel = UILabel()
    let homeScreenButton = UIButton()
    let chooseScreenshotButton = UIButton()
    
    // MARK: - Variables
    weak var delegate: MagicScreenTypeViewControllerDelegate?
    
    // MARK: - Initializers
    init(delegate: MagicScreenTypeViewControllerDelegate) {
        self.delegate = delegate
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
    }
    
    // MARK: - Initialization
    private func setupViews() {
        view.backgroundColor = .black
        view.addSubview(buttonsStackView)
        buttonsStackView.addArrangedSubview(titleLabel)
        buttonsStackView.addArrangedSubview(homeScreenButton)
        buttonsStackView.addArrangedSubview(chooseScreenshotButton)
        
        configureStackView()
        configureTitleLabel()
        configureHomeScreenButton()
        configureChooseScreenshotButton()
    }
    
    private func configureStackView() {
        buttonsStackView.axis = .vertical
        buttonsStackView.alignment = .center
        buttonsStackView.distribution = .fill
        buttonsStackView.spacing = 20
    }
    
    private func configureTitleLabel() {
        titleLabel.text = "Settings"
        titleLabel.font = .monospacedSystemFont(ofSize: 16, weight: .medium)
        titleLabel.textColor = .init(red: 252/255, green: 107/255, blue: 170/255, alpha: 1)
    }
    
    private func configureHomeScreenButton() {
        homeScreenButton.layer.cornerRadius = 8
        homeScreenButton.titleLabel?.font = .monospacedSystemFont(ofSize: 16, weight: .medium)
        homeScreenButton.backgroundColor = .init(red: 31/255, green: 31/255, blue: 36/255, alpha: 1)
        homeScreenButton.setTitleColor(.init(red: 252/255, green: 116/255, blue: 103/255, alpha: 1), for: .normal)
        homeScreenButton.setTitle("Home Screen", for: .normal)
        homeScreenButton.addTarget(self, action: #selector(handleHomeScreenButtonAction), for: .touchUpInside)
    }
    
    private func configureChooseScreenshotButton() {
        chooseScreenshotButton.titleLabel?.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        chooseScreenshotButton.setTitleColor(.init(red: 252/255, green: 107/255, blue: 170/255, alpha: 1), for: .normal)
        chooseScreenshotButton.addTarget(self, action: #selector(handleChooseScreenshotButtonAction), for: .touchUpInside)
        updateChooseScreenshotTitle()
    }
    
    private func updateChooseScreenshotTitle() {
        let title = HomeScreenImageStore.hasCustomImage ? "Change my home screenshot" : "Choose my home screenshot"
        chooseScreenshotButton.setTitle(title, for: .normal)
    }
    
    private func setupConstraints() {
        buttonsStackView.translatesAutoresizingMaskIntoConstraints = false
        homeScreenButton.translatesAutoresizingMaskIntoConstraints = false
        chooseScreenshotButton.translatesAutoresizingMaskIntoConstraints = false
        
        homeScreenButton.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.7).isActive = true
        homeScreenButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        
        // Same width as the main button and taller, so the (small-text) button has a big hit area.
        chooseScreenshotButton.widthAnchor.constraint(equalTo: homeScreenButton.widthAnchor).isActive = true
        chooseScreenshotButton.heightAnchor.constraint(equalToConstant: 64).isActive = true
        
        buttonsStackView.centerXAnchor.constraint(equalTo: view.centerXAnchor).isActive = true
        buttonsStackView.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -20).isActive = true
    }
    
    // MARK: - Actions
    @objc private func handleHomeScreenButtonAction() {
        delegate?.didChooseHomeScreen()
    }
    
    @objc private func handleChooseScreenshotButtonAction() {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }
}

// MARK: - PHPickerViewControllerDelegate
extension MagicScreenTypeViewController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else { return }
        provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
            guard let image = object as? UIImage else { return }
            HomeScreenImageStore.save(image)
            DispatchQueue.main.async { self?.updateChooseScreenshotTitle() }
        }
    }
}
