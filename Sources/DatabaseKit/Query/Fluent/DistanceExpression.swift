import DatabaseTypes

public struct DistanceExpression<Model: Persistable>: Sendable, Hashable {
    public let field: FieldIdentity
    public let center: GeographicPoint

    public var expression: Expression {
        .function(FunctionCall(name: "great_circle_meters", arguments: [
            .column(ColumnRef(field.name)), .literal(.queryValue(.primitive(.geographicPoint(center))))
        ]))
    }

    public static func <= (lhs: Self, rhs: QueryDistance) -> Predicate<Model> {
        .comparison(FieldComparison(field: lhs.field, op: .withinDistance,
            value: .array([.geographicPoint(lhs.center), .float64(rhs.meters)])))
    }
}

extension Field where Root: Persistable {
    public func distance(to center: GeographicPoint) -> DistanceExpression<Root> where Value == GeographicPoint {
        DistanceExpression(field: identity, center: center)
    }

    public func distance(to center: GeographicPoint) -> DistanceExpression<Root> where Value == GeographicPoint? {
        DistanceExpression(field: identity, center: center)
    }
}
