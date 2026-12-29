import Testing
import SwiftUI
@testable import Stagger

// MARK: - Configuration

@Test func testDefaultConfiguration() {
    let config = StaggerConfiguration()

    #expect(config.baseDelay == 0.1)
    guard case .default = config.animationCurve else {
        Issue.record("Expected the default animation curve")
        return
    }
    guard case .priorityThenPosition(.leftToRight) = config.calculationStrategy else {
        Issue.record("Expected higher priorities first, then left to right")
        return
    }
}

@Test func testCustomConfiguration() {
    let config = StaggerConfiguration(
        baseDelay: 0.2,
        animationCurve: .spring(response: 0.4, dampingFraction: 0.7),
        calculationStrategy: .positionOnly(.topToBottom)
    )

    #expect(config.baseDelay == 0.2)
    guard case .positionOnly(.topToBottom) = config.calculationStrategy else {
        Issue.record("Expected top-to-bottom order regardless of priority")
        return
    }
    guard case let .spring(response, dampingFraction) = config.animationCurve else {
        Issue.record("Expected a spring animation")
        return
    }
    #expect(response == 0.4)
    #expect(dampingFraction == 0.7)
}

@Test func testAnimationCurvesResolveToSwiftUIAnimations() {
    typealias Curve = StaggerConfiguration.AnimationCurve

    #expect(Curve.default.animation == .default)
    #expect(Curve.easeIn.animation == .easeIn)
    #expect(Curve.easeOut.animation == .easeOut)
    #expect(Curve.easeInOut.animation == .easeInOut)
    #expect(Curve.spring(response: 0.6, dampingFraction: 0.8).animation == .spring(response: 0.6, dampingFraction: 0.8))
    #expect(Curve.custom(.linear(duration: 0.5)).animation == .linear(duration: 0.5))
}

@Test func testEnvironmentValuesDefaults() {
    let values = EnvironmentValues()

    #expect(values.staggerDelays.isEmpty)
    #expect(values.staggerAnimation == .default)
}

// MARK: - View metadata

private func makeMetadata(
    priority: Double = 0,
    frame: CGRect
) -> StaggerViewMetadata {
    StaggerViewMetadata(
        id: Namespace().wrappedValue,
        priority: priority,
        frameInGlobal: frame
    )
}

@Test func testMetadataGeometry() {
    let item = makeMetadata(frame: CGRect(x: 10, y: 20, width: 100, height: 60))
    let collapsed = makeMetadata(frame: CGRect(x: 10, y: 10, width: 0, height: 50))

    #expect(item.center == CGPoint(x: 60, y: 50))
    #expect(item.area == 6000)
    #expect(collapsed.area == 0)
}

@Test func testDistancesFromViewCenter() {
    let item = makeMetadata(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
    let other = makeMetadata(frame: CGRect(x: 20, y: 20, width: 20, height: 20))

    #expect(item.distance(to: CGPoint(x: 10, y: 10)) == 0)
    #expect(abs(item.distance(to: CGPoint(x: 13, y: 14)) - 5) < 0.001)
    #expect(abs(item.distance(to: other) - 28.284271) < 0.001)
}

@Test func testVerticalSeparationRequiresAGap() {
    let top = makeMetadata(frame: CGRect(x: 0, y: 0, width: 50, height: 40))
    let bottom = makeMetadata(frame: CGRect(x: 0, y: 50, width: 50, height: 40))
    let overlapping = makeMetadata(frame: CGRect(x: 0, y: 30, width: 50, height: 40))
    let touching = makeMetadata(frame: CGRect(x: 0, y: 40, width: 50, height: 40))

    #expect(top.isAbove(bottom))
    #expect(bottom.isBelow(top))
    #expect(!bottom.isAbove(top))
    #expect(!top.isBelow(bottom))
    #expect(!top.isAbove(overlapping))
    #expect(!overlapping.isBelow(top))
    #expect(!top.isAbove(touching))
    #expect(!touching.isBelow(top))
}

@Test func testHorizontalSeparationRequiresAGap() {
    let left = makeMetadata(frame: CGRect(x: 0, y: 0, width: 40, height: 50))
    let right = makeMetadata(frame: CGRect(x: 50, y: 0, width: 40, height: 50))
    let overlapping = makeMetadata(frame: CGRect(x: 30, y: 0, width: 40, height: 50))
    let touching = makeMetadata(frame: CGRect(x: 40, y: 0, width: 40, height: 50))

    #expect(left.isLeftOf(right))
    #expect(right.isRightOf(left))
    #expect(!right.isLeftOf(left))
    #expect(!left.isRightOf(right))
    #expect(!left.isLeftOf(overlapping))
    #expect(!overlapping.isRightOf(left))
    #expect(!left.isLeftOf(touching))
    #expect(!touching.isRightOf(left))
}

// MARK: - Calculation strategies

private func sorted(
    _ items: [StaggerViewMetadata],
    by strategy: StaggerConfiguration.CalculationStrategy
) -> [StaggerViewMetadata] {
    guard case .custom(let comparator) = strategy else {
        Issue.record("Expected custom strategy")
        return items
    }
    return items.sorted(by: comparator)
}

@Test func testRadialStrategy() {
    let center = CGPoint(x: 50, y: 50)
    let near = makeMetadata(frame: CGRect(x: 40, y: 40, width: 20, height: 20))
    let mid = makeMetadata(frame: CGRect(x: 20, y: 50, width: 20, height: 20))
    let far = makeMetadata(priority: 10, frame: CGRect(x: 90, y: 90, width: 20, height: 20))
    let items = [mid, far, near]

    #expect(sorted(items, by: .radial(from: center)) == [far, near, mid])
    #expect(sorted(items, by: .radial(from: center, respectPriority: false)) == [near, mid, far])
}

@Test func testReadingPatternStrategy() {
    // The left item is exactly one row threshold lower than its right-hand neighbor.
    let topLeft = makeMetadata(frame: CGRect(x: 0, y: 20, width: 40, height: 40))
    let topRight = makeMetadata(frame: CGRect(x: 60, y: 0, width: 40, height: 40))
    let bottomLeft = makeMetadata(frame: CGRect(x: 0, y: 60, width: 40, height: 40))
    let bottomRight = makeMetadata(frame: CGRect(x: 60, y: 60, width: 40, height: 40))
    let items = [bottomRight, topRight, bottomLeft, topLeft]

    #expect(sorted(items, by: .readingPattern()) == [topLeft, topRight, bottomLeft, bottomRight])
}

@Test func testBySizeStrategy() {
    // Neither width nor height alone gives the area order.
    let small = makeMetadata(frame: CGRect(x: 0, y: 0, width: 80, height: 5))
    let medium = makeMetadata(frame: CGRect(x: 0, y: 0, width: 20, height: 50))
    let large = makeMetadata(frame: CGRect(x: 0, y: 0, width: 60, height: 40))
    let items = [small, large, medium]

    #expect(sorted(items, by: .bySize()) == [large, medium, small])
    #expect(sorted(items, by: .bySize(largerFirst: false)) == [small, medium, large])
}

@Test func testDiagonalStrategy() {
    let topLeft = makeMetadata(frame: CGRect(x: 10, y: 0, width: 20, height: 20))
    let topRight = makeMetadata(frame: CGRect(x: 100, y: 10, width: 20, height: 20))
    let bottomLeft = makeMetadata(frame: CGRect(x: 0, y: 120, width: 20, height: 20))
    let bottomRight = makeMetadata(frame: CGRect(x: 90, y: 95, width: 80, height: 20))
    let items = [bottomRight, topRight, bottomLeft, topLeft]

    #expect(sorted(items, by: .diagonal()) == [topLeft, topRight, bottomLeft, bottomRight])
    let fromRight = StaggerConfiguration.CalculationStrategy.diagonal(topLeftToBottomRight: false)
    #expect(sorted(items, by: fromRight) == [topRight, bottomRight, topLeft, bottomLeft])
}
