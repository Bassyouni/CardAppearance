//
//  StatusBarView.swift
//  CardAppearance
//

import UIKit

/// A fake status bar. `.classic` is the original minimal look,
/// `.ios27` mimics the current system status bar (time, signal, Wi-Fi, battery capsule).
final class StatusBarView: UIView {
    
    enum Style {
        case classic
        case ios27
    }
    
    let timeLabel = TimeLabel()
    private let style: Style
    private let signalView = UIImageView()
    private let wifiView = UIImageView()
    private let classicBatteryView = BatteryView()
    private let modernBatteryView = ModernBatteryView()
    
    init(style: Style) {
        self.style = style
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupViews() {
        timeLabel.textColor = .white
        addSubview(timeLabel)
        
        switch style {
        case .classic:
            timeLabel.font = .systemFont(ofSize: 15)
            classicBatteryView.translatesAutoresizingMaskIntoConstraints = true
            addSubview(classicBatteryView)
        case .ios27:
            timeLabel.font = .systemFont(ofSize: 17, weight: .semibold)
            let config = UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
            if #available(iOS 16.0, *) {
                signalView.image = UIImage(systemName: "cellularbars", variableValue: 1, configuration: config)
            } else {
                signalView.image = UIImage(systemName: "antenna.radiowaves.left.and.right", withConfiguration: config)
            }
            wifiView.image = UIImage(systemName: "wifi", withConfiguration: config)
            [signalView, wifiView].forEach {
                $0.tintColor = .white
                $0.contentMode = .scaleAspectFit
                addSubview($0)
            }
            addSubview(modernBatteryView)
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width
        // Measured against a real iPhone 16 screenshot: content is centred about 29pt from the top (safe area 59pt).
        let centerY = style == .ios27 ? bounds.height * 0.49 : bounds.height * 0.53
        timeLabel.sizeToFit()
        
        switch style {
        case .classic:
            timeLabel.frame.origin = CGPoint(x: 20, y: centerY - timeLabel.bounds.height / 2)
            let battery = CGSize(width: 25, height: 20)
            classicBatteryView.frame = CGRect(x: width - 15 - battery.width,
                                              y: centerY - battery.height / 2,
                                              width: battery.width, height: battery.height)
        case .ios27:
            // The system centres the time in the area left of the Dynamic Island.
            timeLabel.center = CGPoint(x: width * 0.181, y: centerY)
            let battery = CGSize(width: 27, height: 13)
            modernBatteryView.frame = CGRect(x: width * (1 - 0.082) - battery.width,
                                             y: centerY - battery.height / 2,
                                             width: battery.width, height: battery.height)
            let wifiSize = wifiView.intrinsicContentSize
            wifiView.frame = CGRect(x: modernBatteryView.frame.minX - 7 - wifiSize.width,
                                    y: centerY - wifiSize.height / 2,
                                    width: wifiSize.width, height: wifiSize.height)
            let signalSize = signalView.intrinsicContentSize
            signalView.frame = CGRect(x: wifiView.frame.minX - 6 - signalSize.width,
                                      y: centerY - signalSize.height / 2,
                                      width: signalSize.width, height: signalSize.height)
        }
    }
}

/// Battery capsule that mimics the current iOS look: a rounded body filled up to the battery level, and a small nub.
final class ModernBatteryView: UIView {
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        UIDevice.current.isBatteryMonitoringEnabled = true
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func draw(_ rect: CGRect) {
        let level = UIDevice.current.batteryLevel
        let fraction = CGFloat(level < 0 ? 1 : level) // simulator reports -1
        let nubWidth: CGFloat = 1.5
        let body = CGRect(x: 0, y: 0, width: rect.width - nubWidth - 1, height: rect.height)
        let radius = rect.height * 0.32
        
        let outline = UIBezierPath(roundedRect: body.insetBy(dx: 0.5, dy: 0.5), cornerRadius: radius)
        UIColor.white.withAlphaComponent(0.35).setStroke()
        outline.lineWidth = 1
        outline.stroke()
        
        let inset: CGFloat = 1.5
        let inner = body.insetBy(dx: inset, dy: inset)
        let fill = CGRect(x: inner.minX, y: inner.minY, width: max(inner.height, inner.width * fraction), height: inner.height)
        UIColor.white.setFill()
        UIBezierPath(roundedRect: fill, cornerRadius: radius - inset).fill()
        
        let percent = Int((fraction * 100).rounded())
        let text = NSAttributedString(string: "\(percent)", attributes: [
            .font: UIFont.systemFont(ofSize: rect.height * 0.78, weight: .bold),
            .foregroundColor: UIColor.black.withAlphaComponent(0.85)
        ])
        let textSize = text.size()
        text.draw(at: CGPoint(x: body.midX - textSize.width / 2, y: body.midY - textSize.height / 2))
        
        let nub = CGRect(x: rect.width - nubWidth, y: rect.height * 0.36, width: nubWidth, height: rect.height * 0.28)
        UIColor.white.withAlphaComponent(0.4).setFill()
        UIBezierPath(roundedRect: nub, cornerRadius: nubWidth / 2).fill()
    }
}

/// Label that asks its status bar to re-layout when the text (and so the width) changes.
final class TimeLabel: UILabel {
    override var text: String? {
        didSet { superview?.setNeedsLayout() }
    }
}
