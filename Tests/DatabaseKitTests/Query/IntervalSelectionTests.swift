import DatabaseKit
import DatabaseTypes
import Testing

@Persistable
private struct Schedule {
    var id: String
    var dates: [ClosedRange<Int32>]
    var location: GeographicPoint?
}

@Suite struct IntervalSelectionTests {
    @Test func openEndsAndDisjointOccurrences() throws {
        let date = Schedule.fields.dates
        let value = try (Int32(1)...Int32(2)).encodeFieldValue()
        #expect(try ClosedRange<Int32>.decodeFieldValue(value, field: "period") == 1...2)
        #expect(throws: PersistableDecodingError.self) {
            try ClosedRange<Int32>.decodeFieldValue(.array([.int32(4)]), field: "period")
        }
        guard case .comparison(let start) = date.overlaps(9...),
              case .comparison(let end) = date.overlaps(...1) else {
            Issue.record("Missing comparison")
            return
        }
        #expect(start.value == .array([.int32(9), .null]))
        #expect(end.value == .array([.null, .int32(1)]))
        let selection = try Schedule.select().where(date.overlaps(3...7))
        guard case .function(let call) = selection.definition.filter else {
            Issue.record("Missing interval expression")
            return
        }
        #expect(call.name == "interval_overlaps")
        #expect(call.arguments.count == 3)
    }
    @Test func mismatchedField() throws {
        let date = Field<FluentPerson, [ClosedRange<Int32>]>(identity: FluentPerson.fields.age.identity, type: .object, isArray: true)
        #expect(throws: SelectionConstructionError.self) { try FluentPerson.select().where(date.overlaps(3...7)) }
        let point = try GeographicPoint(latitude: 35, longitude: 139)
        let distance = Schedule.fields.location.distance(to: point)
        let selection = try Schedule.select().where(distance <= .kilometers(150)).orderBy(distance)
        #expect(selection.definition.orderBy?.first?.expression == distance.expression)
    }

    @Test func distanceUnits() throws {
        #expect(try QueryDistance.kilometers(150).meters == 150_000)
        #expect(throws: SelectionConstructionError.self) { try QueryDistance.kilometers(-1) }
        #expect(throws: SelectionConstructionError.self) { try QueryDistance.kilometers(.infinity) }
    }
}

extension IntervalSelectionTests {
    @Test func projectedIntervalsAndNulls() throws {
        let first = try (Int32(2)...Int32(4)).encodeFieldValue()
        let second = try (Int32(6)...Int32(7)).encodeFieldValue()
        let decoded = try [ClosedRange<Int32>].decodeFieldValue(.array([first, second]), field: "dates")
        #expect(decoded == [2...4, 6...7])
        #expect(try GeographicPoint?.decodeFieldValue(.null, field: "location") == nil)
        #expect(throws: PersistableDecodingError.self) {
            try [ClosedRange<Int32>].decodeFieldValue(.array([first, .null]), field: "dates")
        }
    }
}
