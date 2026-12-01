import Foundation

public struct Vector2: Codable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double = 0, y: Double = 0) {
        self.x = x
        self.y = y
    }

    public static let zero = Vector2()
    public static func + (lhs: Vector2, rhs: Vector2) -> Vector2 { .init(x: lhs.x + rhs.x, y: lhs.y + rhs.y) }
    public static func - (lhs: Vector2, rhs: Vector2) -> Vector2 { .init(x: lhs.x - rhs.x, y: lhs.y - rhs.y) }
    public static func * (lhs: Vector2, rhs: Double) -> Vector2 { .init(x: lhs.x * rhs, y: lhs.y * rhs) }
    public static func / (lhs: Vector2, rhs: Double) -> Vector2 { .init(x: lhs.x / rhs, y: lhs.y / rhs) }

    public var length: Double { sqrt(x * x + y * y) }
    public var lengthSquared: Double { x * x + y * y }

    public func normalized() -> Vector2 {
        let len = length
        guard len > 0.0001 else { return .zero }
        return self / len
    }

    public func clamped(max maxLength: Double) -> Vector2 {
        let len = length
        guard len > maxLength, len > 0.0001 else { return self }
        return self / len * maxLength
    }

    public func distance(to other: Vector2) -> Double {
        (self - other).length
    }

    public static func dot(_ a: Vector2, _ b: Vector2) -> Double {
        a.x * b.x + a.y * b.y
    }
}

public extension Double {
    func clamped(_ range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
