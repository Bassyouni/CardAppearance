//
//  CardDragBehavior.swift
//  CardAppearance
//

import CoreGraphics

/// Decides what happens to a dragged card when the finger lifts: spring back to the middle, or slide out and disappear.
///
/// The card follows the finger. It only disappears when it has really been pulled out of the screen, so a small
/// touch or an accidental nudge just springs back and the card stays resettable.
struct CardDragBehavior {
    enum Outcome: Equatable {
        case snapBack
        case exit
    }
    
    /// The card goes away once this much of it (or less) is still on screen. Holding the card by its centre and
    /// dragging to the edge leaves about half of it visible, so this sits just above one half.
    var exitVisibleFraction: CGFloat = 0.55
    /// A quick flick away from the middle also sends the card away, as long as it was pulled a bit first.
    var flickMinVelocity: CGFloat = 1000
    var flickMinDistance: CGFloat = 60
    
    func visibleFraction(of cardRect: CGRect, in screen: CGRect) -> CGFloat {
        guard cardRect.width > 0, cardRect.height > 0 else { return 1 }
        let visible = cardRect.intersection(screen)
        guard !visible.isNull else { return 0 }
        return (visible.width * visible.height) / (cardRect.width * cardRect.height)
    }
    
    /// - Parameters:
    ///   - visibleFraction: how much of the card is still on screen (0...1).
    ///   - translation: how far the card was dragged from its resting position.
    ///   - velocity: the finger velocity when it lifted, in points per second.
    ///   - fingerNearEdge: the finger lifted at the very edge of the screen (it left the screen).
    func outcome(visibleFraction: CGFloat, translation: CGPoint, velocity: CGPoint, fingerNearEdge: Bool) -> Outcome {
        if visibleFraction <= exitVisibleFraction || fingerNearEdge {
            return .exit
        }
        let distance = hypot(translation.x, translation.y)
        let speed = hypot(velocity.x, velocity.y)
        let movingAway = translation.x * velocity.x + translation.y * velocity.y > 0
        if speed >= flickMinVelocity && distance >= flickMinDistance && movingAway {
            return .exit
        }
        return .snapBack
    }
}
