/// The materialized result set of a statement: named columns of copied values.
///
/// SQLite reuses memory for text and blob values on the next step of a statement,
/// so rows are copied out of the statement before creating a data frame.
struct ResultSet {
    /// A named column of values, where `nil` is an SQL `NULL`.
    struct Column {
        var name: String
        var values: [Any?]
    }

    /// The columns of the result set.
    var columns: [Column]
}

// MARK: - PreparedStatement + ResultSet

extension PreparedStatement {
    /// Creates a result set with rows copied out of the statement.
    ///
    /// - Parameter capacity: An integer that represents the number of rows a column can initially store.
    /// - Returns: The result set with copied rows of the statement.
    /// - Throws: ``DatabaseError``
    func resultSet(capacity: Int = 0) throws(DatabaseError) -> ResultSet {
        defer { _reset() }

        var columns: [ResultSet.Column] = (0..<columnCount).map { index in
            var values: [Any?] = []
            values.reserveCapacity(capacity)
            // an empty name counts as no name, like in the TabularData CSV reader
            let name = columnName(at: index) ?? ""
            return ResultSet.Column(name: name.isEmpty ? "Column \(index)" : name, values: values)
        }
        while let row = try row() {
            for index in columns.indices {
                columns[index].values.append(row.value(at: index)?.boxed)
            }
        }
        return ResultSet(columns: columns)
    }
}
