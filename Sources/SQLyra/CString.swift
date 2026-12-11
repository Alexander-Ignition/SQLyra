extension UnsafePointer<CChar>? {
    @inlinable
    var string: String? {
        self.map { String(cString: $0) }
    }
}

extension String {
    /// Calls `body` with the string's UTF-8 bytes as a `CChar` buffer for SQLite text
    /// arguments, keeping the error type of the closure (the `withUTF8` of the standard
    /// library erases it to `any Error`).
    mutating func withSQLiteText<E: Error, R>(
        _ body: (UnsafeBufferPointer<CChar>) throws(E) -> R
    ) throws(E) -> R {
        // `withUTF8` and `withMemoryRebound` take untyped `throws` closures and erase thrown
        // errors to `any Error`. The temporary `Result` carries the error out with its type intact.
        let result = withUTF8 { (buffer: UnsafeBufferPointer<UInt8>) in
            buffer.withMemoryRebound(to: CChar.self) { (chars: UnsafeBufferPointer<CChar>) in
                Result<R, E> { () throws(E) -> R in try body(chars) }
            }
        }
        return try result.get()
    }
}
