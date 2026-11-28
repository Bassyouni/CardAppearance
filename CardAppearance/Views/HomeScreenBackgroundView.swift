//
//  HomeScreenBackgroundView.swift
//  CardAppearance
//

import UIKit

/// Shows a home screen screenshot full screen and paints over the status bar items baked into the
/// screenshot (time on the left, signal/Wi-Fi/battery on the right), so the live fake status bar can sit on top.
final class HomeScreenBackgroundView: UIView {
    
    /// Regions of the screenshot that contain status bar items, as fractions of the image (x0, x1, y0, y1).
    private static let statusBarRegions: [(x0: CGFloat, x1: CGFloat, y0: CGFloat, y1: CGFloat)] = [
        (0.03, 0.32, 0.012, 0.062),   // time
        (0.64, 0.96, 0.012, 0.062)   // signal, Wi-Fi, battery
    ]
    
    private let imageView = UIImageView()
    private let patches: [UIImageView]
    
    init(image: UIImage) {
        patches = Self.statusBarRegions.map { _ in UIImageView() }
        super.init(frame: .zero)
        imageView.image = image
        imageView.contentMode = .scaleToFill
        addSubview(imageView)
        
        for (patch, region) in zip(patches, Self.statusBarRegions) {
            patch.image = image
            patch.contentMode = .scaleToFill
            // Stretch a 1-pixel-tall row from just below the region over the whole region.
            let rowHeight = 1 / max(image.size.height * image.scale, 1)
            patch.layer.contentsRect = CGRect(x: region.x0, y: region.y1 + 0.001,
                                              width: region.x1 - region.x0, height: rowHeight)
            addSubview(patch)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.frame = bounds
        for (patch, region) in zip(patches, Self.statusBarRegions) {
            patch.frame = CGRect(x: bounds.width * region.x0,
                                 y: bounds.height * region.y0,
                                 width: bounds.width * (region.x1 - region.x0),
                                 height: bounds.height * (region.y1 - region.y0))
            applyFeatheredMask(to: patch)
        }
    }
    
    /// Fades the patch edges into the surrounding wallpaper so the patch doesn't show as a rectangle.
    private func applyFeatheredMask(to patch: UIImageView) {
        let size = patch.bounds.size
        guard size.width > 0, size.height > 0, patch.layer.mask?.frame.size != size else { return }
        let blur: CGFloat = 5
        let renderer = UIGraphicsImageRenderer(size: size)
        let rect = renderer.image { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: size).insetBy(dx: blur * 1.6, dy: blur * 1.6))
        }
        guard let input = CIImage(image: rect),
              let blurred = CIFilter(name: "CIGaussianBlur", parameters: [kCIInputImageKey: input, kCIInputRadiusKey: blur])?.outputImage,
              let cgImage = CIContext().createCGImage(blurred, from: input.extent) else { return }
        let mask = CALayer()
        mask.frame = CGRect(origin: .zero, size: size)
        mask.contents = cgImage
        patch.layer.mask = mask
    }
}
