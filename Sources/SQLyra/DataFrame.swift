#if canImport(TabularData)

import TabularData
import Foundation

// MARK: - PreparedStatement + DataFrame

@available(macOS 12, iOS 15, tvOS 15, watchOS 8, *)
extension PreparedStatement {
    /// Creates a new data frame from a prepared statement.
    ///
    /// ```
    /// ┏━━━┳━━━━━━━┳━━━━━━━┳━━━━━━━━┳━━━━━━━━━┓
    /// ┃   ┃ id    ┃ name  ┃ rating ┃ image   ┃
    /// ┃   ┃ <Any> ┃ <Any> ┃ <Any>  ┃ <Any>   ┃
    /// ┡━━━╇━━━━━━━╇━━━━━━━╇━━━━━━━━╇━━━━━━━━━┩
    /// │ 0 │ 1     │ Paul  │ 2.5    │ 3 bytes │
    /// │ 1 │ 2     │ John  │ nil    │ nil     │
    /// └───┴───────┴───────┴────────┴─────────┘
    /// 2 rows, 4 columns
    /// ```
    ///
    /// The result set is first copied out of the statement — SQLite reuses memory for values
    /// on the next step — and its columns then become data frame columns of `Any` values as they are:
    /// a column without a name (or with an empty one) becomes `Column 0`, `Column 1`, … by its position,
    /// and the data frame itself makes duplicate column names unique.
    ///
    /// Columns are `Any`, because SQLite is weakly typed: a declared column type is just an affinity
    /// suggesting a conversion, one result column can mix storage classes in its rows
    /// ("SELECT 1 UNION ALL SELECT 'a'"), and an expression has no declared type at all.
    /// Values are kept unchanged — `Int`, `Double`, `String`, `Data`, or `nil` for an SQL `NULL` —
    /// and you change the type of a column when you know it, for example with `DataFrame.transformColumn`.
    /// @Snippet(path: "SQLyra/Snippets/DataFrame")
    ///
    /// - Parameter capacity: An integer that represents the number of elements the columns can initially store.
    /// - Returns: The data frame that can print a table.
    /// - Throws: ``DatabaseError``
    public func dataFrame(
        capacity: Int = 0
    ) throws(DatabaseError) -> TabularData.DataFrame {
        let columns = try resultSet(capacity: capacity).columns.map {
            TabularData.Column<Any>(name: $0.name, contents: $0.values).eraseToAnyColumn()
        }
        return TabularData.DataFrame(columns: columns)
    }
}

#endif  // TabularData
