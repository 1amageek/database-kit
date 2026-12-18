import DatabaseTypes

/// A canonical successful result independent of a single invocation.
public struct PreparedDatabaseResponse: Sendable {
    private let operation: DatabaseOperationIdentifier
    private let body: ByteString
    private let limits: DatabaseWireLimits

    public var byteCount: Int { body.count }

    fileprivate init(operation: DatabaseOperationIdentifier, body: ByteString, limits: DatabaseWireLimits) {
        self.operation = operation
        self.body = body
        self.limits = limits
    }

    /// Each recipient owns its complete frame. The retained body remains immutable.
    public func frame(requestID: UInt64) throws(DatabaseWireError) -> ByteString {
        try DatabaseWireEncoder(limits: limits).encodeSuccessPayload(
            requestID: requestID, operation: operation, payload: body
        )
    }
}

extension DatabaseWireEncoder {
    /// Encodes an operation result once, without retaining the request or a frame.
    public func prepareResponse<Request, Response>(
        _ operation: DatabaseOperation<Request, Response>,
        response: Response
    ) throws(DatabaseWireError) -> PreparedDatabaseResponse {
        let body = try DatabaseWireWriter.encode(limits: limits) {
            (writer: inout DatabaseWireWriter) throws(DatabaseWireError) in
            try operation.encodeResponseBody(response, into: &writer)
        }
        try validateSuccessPayload(body)
        return PreparedDatabaseResponse(operation: operation.identifier, body: body, limits: limits)
    }
}
