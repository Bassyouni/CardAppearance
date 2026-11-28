//
//  CardDragBehaviorTests.swift
//  CardAppearanceTests
//

import XCTest
@testable import CardAppearance

class CardDragBehaviorTests: XCTestCase {
    
    private let sut = CardDragBehavior()
    private let screen = CGRect(x: 0, y: 0, width: 393, height: 852)
    
    func testVisibleFraction_cardFullyOnScreen_isOne() {
        let card = CGRect(x: 50, y: 200, width: 280, height: 400)
        XCTAssertEqual(sut.visibleFraction(of: card, in: screen), 1, accuracy: 0.001)
    }
    
    func testVisibleFraction_cardHalfOffTheSide_isHalf() {
        let card = CGRect(x: -140, y: 200, width: 280, height: 400)
        XCTAssertEqual(sut.visibleFraction(of: card, in: screen), 0.5, accuracy: 0.001)
    }
    
    func testVisibleFraction_cardCompletelyOffScreen_isZero() {
        let card = CGRect(x: 500, y: 200, width: 280, height: 400)
        XCTAssertEqual(sut.visibleFraction(of: card, in: screen), 0, accuracy: 0.001)
    }
    
    func testOutcome_smallNudge_snapsBack() {
        let outcome = sut.outcome(visibleFraction: 1, translation: CGPoint(x: 12, y: 5), velocity: CGPoint(x: 80, y: 20), fingerNearEdge: false)
        XCTAssertEqual(outcome, .snapBack)
    }
    
    func testOutcome_slowDragStillMostlyOnScreen_snapsBack() {
        let outcome = sut.outcome(visibleFraction: 0.8, translation: CGPoint(x: 150, y: 0), velocity: CGPoint(x: 100, y: 0), fingerNearEdge: false)
        XCTAssertEqual(outcome, .snapBack)
    }
    
    func testOutcome_cardCentreAtTheEdge_exits() {
        let outcome = sut.outcome(visibleFraction: 0.5, translation: CGPoint(x: 200, y: 0), velocity: .zero, fingerNearEdge: false)
        XCTAssertEqual(outcome, .exit)
    }
    
    func testOutcome_fingerLeavesTheScreen_exits() {
        let outcome = sut.outcome(visibleFraction: 0.7, translation: CGPoint(x: 120, y: 0), velocity: CGPoint(x: 50, y: 0), fingerNearEdge: true)
        XCTAssertEqual(outcome, .exit)
    }
    
    func testOutcome_fastFlickAwayFromTheMiddle_exits() {
        let outcome = sut.outcome(visibleFraction: 0.85, translation: CGPoint(x: 90, y: 0), velocity: CGPoint(x: 1500, y: 0), fingerNearEdge: false)
        XCTAssertEqual(outcome, .exit)
    }
    
    func testOutcome_fastFlickBackTowardsTheMiddle_snapsBack() {
        let outcome = sut.outcome(visibleFraction: 0.85, translation: CGPoint(x: 90, y: 0), velocity: CGPoint(x: -1500, y: 0), fingerNearEdge: false)
        XCTAssertEqual(outcome, .snapBack)
    }
    
    func testOutcome_fastButTinyMovement_snapsBack() {
        let outcome = sut.outcome(visibleFraction: 1, translation: CGPoint(x: 20, y: 0), velocity: CGPoint(x: 2000, y: 0), fingerNearEdge: false)
        XCTAssertEqual(outcome, .snapBack)
    }
}
