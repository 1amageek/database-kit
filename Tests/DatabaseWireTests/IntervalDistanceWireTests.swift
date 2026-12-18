import DatabaseKit
import DatabaseTypes
import DatabaseWire
import Testing

@Persistable
private struct ScheduledLocation {
    var id: String
    var dates: [ClosedRange<Int32>]
    var point: GeographicPoint?
}

@Suite struct IntervalDistanceWireTests {
    @Test("Disjoint schedules, open endpoints and distance order retain their exact operands")
    func selectionRoundTrip() throws {
        let center = try GeographicPoint(latitude: 43.068478, longitude: 141.3501693)
        let fields = ScheduledLocation.fields
        let distance = fields.point.distance(to: center)
        let radius = try QueryDistance.kilometers(150)
        let selection = try ScheduledLocation.select(fields.id)
            .where(fields.dates.overlaps(5...))
            .where(distance <= radius)
            .orderBy(distance)
        let statement = QueryStatement.select(selection.definition)
        let encoded = try QueryIRWireFormat.encode(statement)
        let decoded = try QueryIRWireFormat.decode(encoded)
        #expect(decoded == statement)
        #expect(try QueryIRWireFormat.encode(decoded) == encoded)
        let moved = try GeographicPoint(latitude: 43.068479, longitude: 141.3501693)
        let movedOrder = try ScheduledLocation.select(fields.id)
            .where(fields.dates.overlaps(5...))
            .where(distance <= radius)
            .orderBy(fields.point.distance(to: moved))
        #expect(try QueryIRWireFormat.encode(.select(movedOrder.definition)) != encoded)
    }
}
