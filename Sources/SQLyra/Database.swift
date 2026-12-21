import SQLite3

/// SQLite database.
///
/// @Snippet(path: "SQLyra/Snippets/GettingStarted")
public final class Database {
    /// Database open options.
    ///
    /// SQLite C Interface [Flags For File Open Operations](https://www.sqlite.org/c3ref/c_open_autoproxy.html)
    public struct OpenOptions: OptionSet, Sendable {
        /// SQLite flags for opening a database connection.
        public let rawValue: Int32

        public init(rawValue: Int32) {
            self.rawValue = rawValue
        }

        // MARK: - Required

        /// The database  is created if it does not already exist.
        public static let create = OpenOptions(rawValue: SQLITE_OPEN_CREATE)

        /// The database is opened for reading and writing if possible, or reading only if the file is write protected by the operating system.
        ///
        /// In either case the database must already exist, otherwise an error is returned. For historical reasons,
        /// if opening in read-write mode fails due to OS-level permissions, an attempt is made to open it in read-only mode.
        public static let readwrite = OpenOptions(rawValue: SQLITE_OPEN_READWRITE)

        /// The database is opened in read-only mode. If the database does not already exist, an error is returned.
        public static let readonly = OpenOptions(rawValue: SQLITE_OPEN_READONLY)

        // MARK: - Addition

        /// The database will be opened as an in-memory database.
        ///
        /// The database is named by the "filename" argument for the purposes of cache-sharing,
        /// if shared cache mode is enabled, but the "filename" is otherwise ignored.
        public static let memory = OpenOptions(rawValue: SQLITE_OPEN_MEMORY)

        /// The database connection comes up in "extended result code mode".
        ///
        /// @Snippet(path: "SQLyra/Snippets/ErrorCodes")
        public static let extendedResultCode = OpenOptions(rawValue: SQLITE_OPEN_EXRESCODE)

        /// The filename can be interpreted as a URI if this flag is set.
        public static let uri = OpenOptions(rawValue: SQLITE_OPEN_URI)

        /// The database filename is not allowed to contain a symbolic link.
        public static let noFollow = OpenOptions(rawValue: SQLITE_OPEN_NOFOLLOW)

        // MARK: - Threading modes

        /// The new database connection will use the "multi-thread" threading mode.
        ///
        /// This means that separate threads are allowed to use SQLite at the same time, as long as each thread is using a different database connection.
        ///
        /// [Using SQLite in multi-threaded Applications](https://www.sqlite.org/threadsafe.html)
        public static let noMutex = OpenOptions(rawValue: SQLITE_OPEN_NOMUTEX)

        /// The new database connection will use the "serialized" threading mode.
        ///
        /// This means the multiple threads can safely attempt to use the same database connection at the same time.
        /// (Mutexes will block any actual concurrency, but in this mode there is no harm in trying.)
        ///
        /// [Using SQLite in multi-threaded Applications](https://www.sqlite.org/threadsafe.html)
        public static let fullMutex = OpenOptions(rawValue: SQLITE_OPEN_FULLMUTEX)

        // MARK: - Cache modes

        /// The database is opened shared cache enabled.
        ///
        /// - Warning: The use of shared cache mode is discouraged and hence shared cache capabilities may be omitted
        ///            from many builds of SQLite. In such cases, this option is a no-op.
        ///
        /// [SQLite Shared-Cache mode](https://www.sqlite.org/sharedcache.html)
        public static let sharedCache = OpenOptions(rawValue: SQLITE_OPEN_SHAREDCACHE)

        /// The database is opened shared cache disabled.
        ///
        /// [SQLite Shared-Cache mode](https://www.sqlite.org/sharedcache.html)
        public static let privateCache = OpenOptions(rawValue: SQLITE_OPEN_PRIVATECACHE)

        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS)

        // MARK: - File Protection

        /// The file is stored in an encrypted format on disk and cannot be read from or written to while the device is locked or booting.
        ///
        /// Creates the database file with the `NSFileProtectionComplete` attribute.
        ///
        /// [Encrypting your app's files](https://developer.apple.com/documentation/uikit/encrypting-your-app-s-files)
        ///
        /// @Snippet(path: "SQLyra/Snippets/FileProtection")
        public static let fileProtectionComplete = OpenOptions(
            rawValue: SQLITE_OPEN_FILEPROTECTION_COMPLETE
        )

        /// The file is stored in an encrypted format on disk after it is closed.
        ///
        /// Creates the database file with the `NSFileProtectionCompleteUnlessOpen` attribute.
        ///
        /// [Encrypting your app's files](https://developer.apple.com/documentation/uikit/encrypting-your-app-s-files)
        ///
        /// @Snippet(path: "SQLyra/Snippets/FileProtection")
        public static let fileProtectionCompleteUnlessOpen = OpenOptions(
            rawValue: SQLITE_OPEN_FILEPROTECTION_COMPLETEUNLESSOPEN
        )

        /// The file is stored in an encrypted format on disk and cannot be accessed until after the device has booted.
        ///
        /// Creates the database file with the `NSFileProtectionCompleteUntilFirstUserAuthentication` attribute.
        ///
        /// [Encrypting your app's files](https://developer.apple.com/documentation/uikit/encrypting-your-app-s-files)
        ///
        /// @Snippet(path: "SQLyra/Snippets/FileProtection")
        public static let fileProtectionCompleteUntilFirstUserAuthentication = OpenOptions(
            rawValue: SQLITE_OPEN_FILEPROTECTION_COMPLETEUNTILFIRSTUSERAUTHENTICATION
        )

        #endif
    }

    /// SQLite db handle.
    private(set) var db: OpaquePointer!

    /// Return the filename for a database connection.
    ///
    /// If database is a temporary or in-memory database, then this function will return either a nil or an empty string.
    /// - SeeAlso: ``Database/OpenOptions/memory``
    public var filename: String? { sqlite3_db_filename(db, nil).string }

    /// Determine if a database is read-only.
    ///
    /// - SeeAlso: ``Database/OpenOptions/readonly``
    public var isReadonly: Bool { sqlite3_db_readonly(db, nil) == 1 }

    /// Opening a new database connection.
    ///
    /// SQLite C Interface [Opening A New Database Connection](https://www.sqlite.org/c3ref/open.html).
    /// - Parameters:
    ///   - filename: Relative or absolute path to the database file.
    ///   - options: The options parameter must include, at a minimum, one of the following three option combinations:
    ///   ``Database/OpenOptions/readonly``, ``Database/OpenOptions/readwrite``, ``Database/OpenOptions/create``.
    /// - Returns: A new database connection.
    /// - Throws: ``DatabaseError``
    public static func open(at filename: String, options: OpenOptions = []) throws(DatabaseError) -> Database {
        let database = Database()
        let code = sqlite3_open_v2(filename, &database.db, options.rawValue, nil)
        try database.check(code)
        return database
    }

    /// Opening a new in-memory database connection.
    ///
    /// Each call creates a new empty database, not shared with other connections.
    /// The database exists only as long as the connection is open.
    /// The connection is always open with ``Database/OpenOptions/extendedResultCode``.
    ///
    /// SQLite C Interface [In-Memory Databases](https://www.sqlite.org/inmemorydb.html)
    /// - Returns: A new in-memory database connection.
    /// - Throws: ``DatabaseError``
    public static func inMemory() throws(DatabaseError) -> Database {
        try open(at: ":memory:", options: [.readwrite, .memory, .extendedResultCode])
    }

    /// Use ``Database/open(at:options:)``.
    private init() {}

    deinit {
        let code = sqlite3_close_v2(db)
        assert(code == SQLITE_OK, "sqlite3_close_v2(): \(code)")
    }

    /// One-step query execution Interface.
    ///
    /// The convenience wrapper around ``Database/prepare(_:)`` and ``PreparedStatement``,
    /// that allows an application to run multiple statements of SQL without having to use a lot code.
    ///
    /// - Parameter sql: UTF-8 encoded, semicolon-separate SQL statements to be evaluated.
    /// - Throws: ``DatabaseError``
    public func execute(_ sql: String) throws(DatabaseError) {
        try check(sqlite3_exec(db, sql, nil, nil, nil))
    }

    /// Compiling an SQL statement.
    ///
    /// To execute an SQL statement, it must first be compiled into a byte-code program using one of these routines.
    /// Or, in other words, these routines are constructors for the prepared statement object.
    ///
    /// - Parameter sql: The statement to be compiled, encoded as UTF-8.
    /// - Returns: A compiled prepared statement that can be executed.
    /// - Throws: ``DatabaseError``
    public func prepare(_ sql: String) throws(DatabaseError) -> PreparedStatement {
        var stmt: OpaquePointer!
        try check(sqlite3_prepare_v2(db, sql, -1, &stmt, nil))
        return PreparedStatement(stmt: stmt, database: self)
    }

    // MARK: - Error Codes And Messages

    /// If the most recent `sqlite3_*` API call associated with database connection failed,
    /// then the property returns the numeric result code or extended result code for that API call.
    ///
    /// SQLite C Interface
    /// - [Result and Error Codes](https://www.sqlite.org/rescode.html)
    /// - [Error Codes And Messages](https://www.sqlite.org/c3ref/errcode.html)
    /// @Snippet(path: "SQLyra/Snippets/ErrorCodes")
    public var errorCode: Int32 { sqlite3_errcode(db) }

    /// Returns the extended result code even when extended result codes are disabled.
    ///
    /// SQLite C Interface
    /// - [Result and Error Codes](https://www.sqlite.org/rescode.html)
    /// - [Error Codes And Messages](https://www.sqlite.org/c3ref/errcode.html)
    /// @Snippet(path: "SQLyra/Snippets/ErrorCodes")
    public var extendedErrorCode: Int32 { sqlite3_extended_errcode(db) }

    /// Enable or disable extended result codes.
    ///
    /// The extended result codes are disabled by default for historical compatibility.
    ///
    /// SQLite C Interface
    /// - [Result and Error Codes](https://www.sqlite.org/rescode.html)
    /// - [Error Codes And Messages](https://www.sqlite.org/c3ref/errcode.html)
    /// - [Enable Or Disable Extended Result Codes](https://www.sqlite.org/c3ref/extended_result_codes.html)
    /// @Snippet(path: "SQLyra/Snippets/ErrorCodes")
    public func setExtendedResultCodesEnabled(_ onOff: Bool) {
        sqlite3_extended_result_codes(db, onOff ? 1 : 0)
    }

    /// Return English-language text that describes the error, or NULL if no error message is available.
    ///
    /// The error string might be overwritten by subsequent calls to other SQLite interface functions.
    ///
    /// SQLite C Interface
    /// - [Result and Error Codes](https://www.sqlite.org/rescode.html)
    /// - [Error Codes And Messages](https://www.sqlite.org/c3ref/errcode.html)
    /// @Snippet(path: "SQLyra/Snippets/ErrorCodes")
    public var errorMessage: String? { sqlite3_errmsg(db).string }

    func error(code: Int32) -> DatabaseError {
        DatabaseError(code: code, message: errorMessage)
    }

    func check(_ code: Int32, _ success: Int32 = SQLITE_OK) throws(DatabaseError) {
        guard code == success else {
            throw error(code: code)
        }
        // success
    }

    // MARK: - Changes

    /// The rowid of the most recent successful `INSERT` statement on this database connection.
    ///
    /// `UPDATE` and `DELETE` statements do not change the value.
    /// An `INSERT` that is subsequently rolled back is still considered successful,
    /// so the value may keep pointing to a row that no longer exists.
    ///
    /// The setter only assigns the reported value without inserting a row - it does not affect rowid generation:
    /// the next `INSERT` overwrites the value and picks its own rowid.
    /// Applications rarely need the setter: it exists for ORM layers and for implementations that perform
    /// internal `INSERT`s (for example, virtual tables flushing data to disk) to restore the value
    /// to what it was before those internal inserts.
    ///
    /// - Warning: If the `INSERT` occurs within a trigger, the value is only visible while the trigger is running.
    ///            Once the trigger ends, the value reverts to what it was before the trigger fired.
    ///
    /// SQLite C Interface
    /// - [Last Insert Rowid](https://www.sqlite.org/c3ref/last_insert_rowid.html)
    /// - [Set the Last Insert Rowid value](https://www.sqlite.org/c3ref/set_last_insert_rowid.html)
    /// @Snippet(path: "SQLyra/Snippets/Changes")
    public var lastInsertRowId: Int64 {
        get {
            sqlite3_last_insert_rowid(db)
        }
        set {
            sqlite3_set_last_insert_rowid(db, newValue)
        }
    }

    /// The number of rows inserted, updated or deleted by the most recent `INSERT`, `UPDATE` or `DELETE` statement.
    ///
    /// Only changes made directly by the statement are considered - auxiliary changes
    /// caused by triggers, foreign key actions or REPLACE constraint resolution are not counted.
    ///
    /// Statements other than `INSERT`, `UPDATE` and `DELETE`, such as `SELECT`, do not reset the counter.
    ///
    /// SQLite C Interface [Count The Number Of Rows Modified](https://www.sqlite.org/c3ref/changes.html)
    /// @Snippet(path: "SQLyra/Snippets/Changes")
    public var changes: Int64 {
        if #available(macOS 12.3, iOS 15.4, watchOS 8.5, tvOS 15.4, *) {
            sqlite3_changes64(db)
        } else {
            Int64(sqlite3_changes(db))
        }
    }

    /// The total number of rows inserted, updated or deleted since the database connection was opened.
    ///
    /// Unlike ``Database/changes``, the total also includes auxiliary changes
    /// caused by triggers, foreign key actions or REPLACE constraint resolution.
    ///
    /// SQLite C Interface [Total Number Of Rows Modified](https://www.sqlite.org/c3ref/total_changes.html)
    /// @Snippet(path: "SQLyra/Snippets/Changes")
    public var totalChanges: Int64 {
        if #available(macOS 12.3, iOS 15.4, watchOS 8.5, tvOS 15.4, *) {
            sqlite3_total_changes64(db)
        } else {
            Int64(sqlite3_total_changes(db))
        }
    }
}
