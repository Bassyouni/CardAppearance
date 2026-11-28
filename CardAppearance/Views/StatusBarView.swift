//
//  StatusBarView.swift
//  CardAppearance
//

import UIKit
import Network

/// A fake status bar. `.classic` is the original minimal look,
/// `.ios27` mimics the current system status bar (time, signal, Wi-Fi, battery capsule).
final class StatusBarView: UIView {
    
    enum Style {
        case classic
        case ios27
    }
    
    let timeLabel = TimeLabel()
    private let style: Style
    private let signalView = SignalBarsView()
    private let wifiView = UIImageView()
    private let classicBatteryView = BatteryView()
    private let modernBatteryView = ModernBatteryView()
    
    private let networkMonitor = NWPathMonitor()
    
    init(style: Style) {
        self.style = style
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        setupViews()
        startMonitoringWifi()
    }
    
    deinit {
        networkMonitor.cancel()
    }
    
    /// Like the system bar, only shows the Wi-Fi icon while the phone is actually on Wi-Fi.
    private func startMonitoringWifi() {
        guard style == .ios27 else { return }
        networkMonitor.pathUpdateHandler = { [weak self] path in
            let hasWifi = path.status == .satisfied && path.usesInterfaceType(.wifi)
            DispatchQueue.main.async {
                self?.wifiView.isHidden = !hasWifi
                self?.setNeedsLayout()
            }
        }
        networkMonitor.start(queue: DispatchQueue(label: "StatusBarView.network"))
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupViews() {
        timeLabel.textColor = .white
        addSubview(timeLabel)
        
        switch style {
        case .classic:
            timeLabel.font = .monospacedDigitSystemFont(ofSize: 15, weight: .regular)
            classicBatteryView.translatesAutoresizingMaskIntoConstraints = true
            addSubview(classicBatteryView)
        case .ios27:
            // Fixed-width digits, so the time doesn't jiggle when the numbers change.
            timeLabel.font = .monospacedDigitSystemFont(ofSize: 17, weight: .semibold)
            let wifiConfig = UIImage.SymbolConfiguration(pointSize: 16.5, weight: .semibold)
            wifiView.image = UIImage(systemName: "wifi", withConfiguration: wifiConfig)
            wifiView.tintColor = .white
            wifiView.contentMode = .scaleAspectFit
            addSubview(signalView)
            addSubview(wifiView)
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
            let battery = CGSize(width: 27.5, height: 14)
            modernBatteryView.frame = CGRect(x: width * (1 - 0.082) - battery.width,
                                             y: centerY - battery.height / 2,
                                             width: battery.width, height: battery.height)
            var nextIconTrailing = modernBatteryView.frame.minX - 5.5
            if !wifiView.isHidden {
                let wifiSize = wifiView.intrinsicContentSize
                wifiView.frame = CGRect(x: nextIconTrailing - wifiSize.width,
                                        y: centerY - wifiSize.height / 2,
                                        width: wifiSize.width, height: wifiSize.height)
                nextIconTrailing = wifiView.frame.minX - 4.8
            }
            let signalSize = SignalBarsView.size
            signalView.frame = CGRect(x: nextIconTrailing - signalSize.width,
                                      y: centerY - signalSize.height / 2,
                                      width: signalSize.width, height: signalSize.height)
        }
    }
}

/// Four rounded signal bars like the system's. Bars above `activeBars` are dimmed.
final class SignalBarsView: UIView {
    static let size = CGSize(width: 19.4, height: 13)
    
    var activeBars = 4 {
        didSet { setNeedsDisplay() }
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func draw(_ rect: CGRect) {
        let heights: [CGFloat] = [6.1, 9.4, 11.3, 13]
        let barWidth: CGFloat = 3.3
        let pitch: CGFloat = 5.4
        for (index, height) in heights.enumerated() {
            let bar = CGRect(x: CGFloat(index) * pitch, y: rect.height - height, width: barWidth, height: height)
            UIColor.white.withAlphaComponent(index < activeBars ? 1 : 0.35).setFill()
            UIBezierPath(roundedRect: bar, cornerRadius: barWidth / 2).fill()
        }
    }
}

/// Battery that mimics the current iOS look: a dim body, a white fill up to the battery level, the level
/// number cut out of the fill (so the wallpaper shows through), and a small nub.
final class ModernBatteryView: UIView {
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        UIDevice.current.isBatteryMonitoringEnabled = true
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        let level = UIDevice.current.batteryLevel
        let fraction = CGFloat(level < 0 ? 1 : level) // the simulator reports -1
        let nubSize = CGSize(width: 2, height: 5)
        let nubGap: CGFloat = 1
        let body = CGRect(x: 0, y: 0, width: rect.width - nubSize.width - nubGap, height: rect.height)
        let radius = rect.height * 0.3
        
        // Dim body, then the white level fill on top of it.
        UIColor.white.withAlphaComponent(0.35).setFill()
        UIBezierPath(roundedRect: body, cornerRadius: radius).fill()
        
        context.saveGState()
        UIBezierPath(roundedRect: body, cornerRadius: radius).addClip()
        UIColor.white.setFill()
        let fill = CGRect(x: 0, y: 0, width: body.width * fraction, height: body.height)
        UIBezierPath(roundedRect: fill, cornerRadius: radius).fill()
        context.restoreGState()
        
        // Level number, punched out of the body.
        let percent = Int((fraction * 100).rounded())
        let text = NSAttributedString(string: "\(percent)", attributes: [
            .font: UIFont.systemFont(ofSize: rect.height * 0.72, weight: .bold),
            .foregroundColor: UIColor.black
        ])
        let textSize = text.size()
        context.setBlendMode(.clear)
        text.draw(at: CGPoint(x: body.midX - textSize.width / 2, y: body.midY - textSize.height / 2))
        context.setBlendMode(.normal)
        
        let nub = CGRect(x: rect.width - nubSize.width, y: (rect.height - nubSize.height) / 2,
                         width: nubSize.width, height: nubSize.height)
        UIColor.white.withAlphaComponent(0.4).setFill()
        UIBezierPath(roundedRect: nub, cornerRadius: nubSize.width / 2).fill()
    }
}

/// Label that asks its status bar to re-layout when the text (and so the width) changes.
final class TimeLabel: UILabel {
    override var text: String? {
        didSet { superview?.setNeedsLayout() }
    }
}
