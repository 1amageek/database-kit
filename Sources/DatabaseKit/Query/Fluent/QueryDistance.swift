import DatabaseTypes

/// A nonnegative, finite length. Query operands always use meters.
public struct QueryDistance: Hashable, Sendable {
    public let meters: Double

    public static func meters(_ value: Double) throws(SelectionConstructionError) -> Self {
        guard value.isFinite, value >= 0 else { throw .invalidDistance }
        return Self(meters: value)
    }

    public static func kilometers(_ value: Double) throws(SelectionConstructionError) -> Self {
        try meters(value * 1_000)
    }
}
