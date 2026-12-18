import DatabaseTypes

/// Endpoints stay paired in storage, including in arrays of intervals.
extension ClosedRange: FieldValueEncodable where Bound: FixedWidthInteger & SignedInteger & FieldValueRepresentable {
    public static var fieldSchemaType: FieldSchemaType { .object }

    public func encodeFieldValue() throws(PersistableEncodingError) -> FieldValue {
        do {
            return .object(try FieldObject([("lower", lowerBound.fieldValue), ("upper", upperBound.fieldValue)]))
        } catch {
            throw .invalidScalar(type: "ClosedRange", reason: "Invalid endpoint encoding")
        }
    }
}

extension ClosedRange: FieldValueDecodable where Bound: FixedWidthInteger & SignedInteger & FieldValueDecodable {
    public static func decodeFieldValue(_ value: FieldValue, field: String) throws(PersistableDecodingError) -> Self {
        guard case .object(let object) = value, object.count == 2,
              let first = object["lower"], let last = object["upper"] else {
            throw .invalidValue(field: field, expected: "paired integral endpoints")
        }
        let start = try Bound.decodeFieldValue(first, field: field)
        let end = try Bound.decodeFieldValue(last, field: field)
        guard start <= end else { throw .invalidValue(field: field, expected: "ordered endpoints") }
        return start...end
    }
}

extension Field where Root: Persistable {
    private func intervalPredicate(_ lower: FieldValue, _ upper: FieldValue) -> Predicate<Root> {
        .comparison(FieldComparison(field: identity, op: .overlaps, value: .array([lower, upper])))
    }

    public func overlaps<Bound>(_ range: ClosedRange<Bound>) -> Predicate<Root>
    where Value == ClosedRange<Bound>, Bound: FixedWidthInteger & SignedInteger & FieldValueRepresentable {
        intervalPredicate(range.lowerBound.fieldValue, range.upperBound.fieldValue)
    }

    public func overlaps<Bound>(_ range: PartialRangeFrom<Bound>) -> Predicate<Root>
    where Value == ClosedRange<Bound>, Bound: FixedWidthInteger & SignedInteger & FieldValueRepresentable {
        intervalPredicate(range.lowerBound.fieldValue, .null)
    }

    public func overlaps<Bound>(_ range: PartialRangeThrough<Bound>) -> Predicate<Root>
    where Value == ClosedRange<Bound>, Bound: FixedWidthInteger & SignedInteger & FieldValueRepresentable {
        intervalPredicate(.null, range.upperBound.fieldValue)
    }

    public func overlaps<Bound>(_ range: ClosedRange<Bound>) -> Predicate<Root>
    where Value == [ClosedRange<Bound>], Bound: FixedWidthInteger & SignedInteger & FieldValueRepresentable {
        intervalPredicate(range.lowerBound.fieldValue, range.upperBound.fieldValue)
    }

    public func overlaps<Bound>(_ range: PartialRangeFrom<Bound>) -> Predicate<Root>
    where Value == [ClosedRange<Bound>], Bound: FixedWidthInteger & SignedInteger & FieldValueRepresentable {
        intervalPredicate(range.lowerBound.fieldValue, .null)
    }

    public func overlaps<Bound>(_ range: PartialRangeThrough<Bound>) -> Predicate<Root>
    where Value == [ClosedRange<Bound>], Bound: FixedWidthInteger & SignedInteger & FieldValueRepresentable {
        intervalPredicate(.null, range.upperBound.fieldValue)
    }
}
