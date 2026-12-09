import SQLyra
import Testing

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS)
import Foundation
import TabularData

struct DataFrameTests {
    private let db: Database

    init() throws {
        db = try Database.open(at: ":memory:", options: [.readwrite, .memory])
        try db.execute(Contact.table)
        try db.prepare(Contact.insert).bind(parameters: 5, "A").execute()
    }

    @available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
    @Test func `values are kept as they are`() throws {
        let df = try db.prepare(
            "SELECT 1 AS v UNION ALL SELECT 2.5 UNION ALL SELECT 'a' UNION ALL SELECT x'01' UNION ALL SELECT NULL;"
        ).dataFrame()
        // values are kept as they are in `Any`
        let column = df[column: 0, Any.self]
        #expect(column[0] as? Int == 1)
        #expect(column[1] as? Double == 2.5)
        #expect(column[2] as? String == "a")
        #expect(column[3] as? Data == Data([1]))
        #expect(column[4] == nil)
    }

    @available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
    @Test func `user changes column types`() throws {
        var df = try db.prepare("SELECT 1.0 AS v, NULL AS n;").dataFrame()
        df.transformColumn("v") { (value: Any?) in value as? Double ?? 0 }
        df.transformColumn("n") { (value: Any?) in value as? String ?? "none" }
        #expect(df.columns.map { String(describing: $0.wrappedElementType) } == ["Double", "String"])
        #expect(Array(df[column: 0, Double.self]) == [1.0])
        #expect(Array(df[column: 1, String.self]) == ["none"])
    }

    @available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
    @Test func `empty result`() throws {
        let df = try db.prepare("SELECT id, name FROM contacts WHERE 0;").dataFrame()
        #expect(df.columns.map(\.name) == ["id", "name"])
        #expect(df.rows.count == 0)
    }

    @available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
    @Test func `duplicate column names`() throws {
        let df = try db.prepare("SELECT 1 AS a, 2 AS a, 3 AS a;").dataFrame()
        // the data frame makes duplicate names unique
        #expect(df.columns.map(\.name) == ["a", "a.1", "a.2"])
    }

    @available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
    @Test func `unnamed columns`() throws {
        let df = try db.prepare(#"SELECT 1 AS "", 2 AS ""; "#).dataFrame()
        // an empty name counts as no name and becomes a position, like in TabularData
        #expect(df.columns.map(\.name) == ["Column 0", "Column 1"])
    }
}
#endif  // Apple
