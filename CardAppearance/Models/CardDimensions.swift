//
//  CardDimensions.swift
//  CardAppearance
//

import UIKit

/// The size of a standard poker-size playing card (like a Bicycle deck): 2.5 x 3.5 inches, so the card on
/// screen can be the same physical size as the real card held against the phone.
enum CardDimensions {
    static let widthInches: CGFloat = 2.5
    static let heightInches: CGFloat = 3.5
    /// Real cards have 1/8 inch rounded corners.
    static let cornerRadiusInches: CGFloat = 0.125
    
    /// Points per physical inch, from the typical pixel density of each kind of screen
    /// (460 ppi at 3x for modern iPhones, 326 ppi at 2x for older ones, 264 ppi at 2x for iPads).
    static func pointsPerInch(idiom: UIUserInterfaceIdiom = UIDevice.current.userInterfaceIdiom,
                              scale: CGFloat = UIScreen.main.scale) -> CGFloat {
        switch (idiom, scale) {
        case (.pad, _): return 264 / scale
        case (_, 3...): return 460 / scale
        default: return 326 / scale
        }
    }
    
    /// The card size in points. It is shrunk (keeping the 5:7 shape) only if it would not fit in `bounds`.
    static func size(fitting bounds: CGSize,
                     pointsPerInch: CGFloat = CardDimensions.pointsPerInch()) -> CGSize {
        let fullSize = CGSize(width: widthInches * pointsPerInch, height: heightInches * pointsPerInch)
        let shrink = min(1, bounds.width / fullSize.width, bounds.height / fullSize.height)
        return CGSize(width: fullSize.width * shrink, height: fullSize.height * shrink)
    }
}
