import SQLite3
import SQLyra
import Testing

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS)
import Foundation
#else
import FoundationEssentials
#endif

extension Database.OpenOptions: CustomTestStringConvertible {
    public var testDescription: String {
        String(rawValue, radix: 16, uppercase: true)
    }
}

struct DatabaseTests {

    @Test(arguments: [
        (Database.OpenOptions.create, SQLITE_OPEN_CREATE),
        (Database.OpenOptions.readwrite, SQLITE_OPEN_READWRITE),
        (Database.OpenOptions.readonly, SQLITE_OPEN_READONLY),
        (Database.OpenOptions.memory, SQLITE_OPEN_MEMORY),
        (Database.OpenOptions.extendedResultCode, SQLITE_OPEN_EXRESCODE),
        (Database.OpenOptions.uri, SQLITE_OPEN_URI),
        (Database.OpenOptions.noFollow, SQLITE_OPEN_NOFOLLOW),
        (Database.OpenOptions.noMutex, SQLITE_OPEN_NOMUTEX),
        (Database.OpenOptions.fullMutex, SQLITE_OPEN_FULLMUTEX),
        (Database.OpenOptions.sharedCache, SQLITE_OPEN_SHAREDCACHE),
        (Database.OpenOptions.privateCache, SQLITE_OPEN_PRIVATECACHE),
    ])
    func open(options: Database.OpenOptions, expected: Int32) {
        #expect(options.rawValue == expected)
    }

    @Test(.temporaryDirectory)
    func open() throws {
        let url = try #require(Test.temporaryDirectory).appendingPathComponent("SQLyra.db")
        let database = try Database.open(at: url.path, options: [.readwrite, .create])
        let filename = try #require(database.filename)
        #expect(!database.isReadonly)
        #expect(URL(fileURLWithPath: filename).standardizedFileURL == url.standardizedFileURL)
        #expect(FileManager.default.fileExists(atPath: url.path))
    }

    @Test func openError() {
        #expect(throws: DatabaseError.self) {
            try Database.open(at: "db.sqlite", options: [])
        }
    }

    @Test func memory() throws {
        let database = try Database.open(at: ":memory:", options: [.readwrite, .memory])
        #expect(!database.isReadonly)
        #expect(database.filename == "")
    }

    @Test func readonly() throws {
        let database = try Database.open(at: ":memory:", options: [.readonly, .memory])
        #expect(database.isReadonly)
        #expect(database.filename == "")
    }

    @Test func execute() throws {
        let database = try Database.open(at: ":memory:", options: [.readwrite, .memory])

        let sql = """
            CREATE TABLE contacts(id INT PRIMARY KEY NOT NULL, name TEXT);
            INSERT INTO contacts (id, name) VALUES (1, 'Paul');
            INSERT INTO contacts (id, name) VALUES (2, 'John');
            """
        try database.execute(sql)

        struct Contact: Codable, Equatable {
            let id: Int
            let name: String
        }
        let contacts = try database.prepare("SELECT * FROM contacts;").array(Contact.self)
        let expected = [
            Contact(id: 1, name: "Paul"),
            Contact(id: 2, name: "John"),
        ]
        #expect(contacts == expected)
    }

    struct ErrorCodes {

        @Test func defaults() throws {
            let database = try Database.open(at: ":memory:", options: [.readwrite, .memory])
            try expect(errorCode: SQLITE_CONSTRAINT, database)
        }

        @Test func extendedResultCodeOption() throws {
            let database = try Database.open(at: ":memory:", options: [.readwrite, .memory, .extendedResultCode])
            try expect(errorCode: 1299, database)
        }

        @Test func setExtendedResultCodesEnabled() throws {
            let database = try Database.open(at: ":memory:", options: [.readwrite, .memory])
            database.setExtendedResultCodesEnabled(true)
            try expect(errorCode: 1299, database)
        }

        @Test func setExtendedResultCodesDisabled() throws {
            let database = try Database.open(at: ":memory:", options: [.readwrite, .memory, .extendedResultCode])
            database.setExtendedResultCodesEnabled(false)
            try expect(errorCode: SQLITE_CONSTRAINT, database)
        }

        private func expect(errorCode: Int32, _ database: Database) throws {
            try #require(database.errorCode == SQLITE_OK)
            try #require(database.extendedErrorCode == SQLITE_OK)
            try #require(database.errorMessage == "not an error")

            try database.execute(
                "CREATE TABLE employees (id INT PRIMARY KEY NOT NULL, name TEXT);"
            )
            let error = #expect(throws: DatabaseError.self) {
                try database.execute("INSERT INTO employees (name) VALUES ('John');")
            }
            #expect(error?.code == errorCode)
            #expect(error?.codeDescription == "constraint failed")
            #expect(error?.message == "NOT NULL constraint failed: employees.id")

            #expect(database.errorCode == errorCode)
            #expect(database.extendedErrorCode == 1299)  // SQLITE_CONSTRAINT_NOTNULL
            #expect(database.errorMessage == "NOT NULL constraint failed: employees.id")
        }
    }

    struct Changes {
        private let db: Database

        init() throws {
            db = try Database.orders()
        }

        @Test func lastInsertRowId() throws {
            #expect(db.lastInsertRowId == 0, "before any INSERT")

            try db.execute("INSERT INTO orders (customer) VALUES ('Alex');")
            #expect(db.lastInsertRowId == 1, "orders.id of 'Alex'")

            try db.execute("INSERT INTO orders (customer) VALUES ('John');")
            #expect(db.lastInsertRowId == 2, "orders.id of 'John'")

            try db.execute("UPDATE orders SET customer = 'Alexander' WHERE id = 2;")
            #expect(db.lastInsertRowId == 2, "UPDATE does not change it")

            try db.execute("DELETE FROM orders WHERE id = 1;")
            #expect(db.lastInsertRowId == 2, "DELETE does not change it")

            try db.execute("INSERT INTO orders (customer) VALUES ('Steve');")
            #expect(db.lastInsertRowId == 3, "orders.id of 'Steve'")
        }

        @Test func setLastInsertRowId() throws {
            try db.execute("INSERT INTO orders (customer) VALUES ('Alex');")
            #expect(db.lastInsertRowId == 1, "orders.id of 'Alex'")

            db.lastInsertRowId = 100  // e.g. after `ROLLBACK`
            #expect(db.lastInsertRowId == 100, "assigned value")

            try db.execute("INSERT INTO orders (customer) VALUES ('John');")
            #expect(db.lastInsertRowId == 2, "the next INSERT overwrites the assigned 100")
        }

        @Test func changes() throws {
            try db.execute("INSERT INTO orders (customer) VALUES ('Bob');")
            #expect(db.changes == 1, "INSERT: one row in orders")

            try db.execute("INSERT INTO order_items (order_id, product, qty) VALUES (1, 'Apple', 3);")
            #expect(db.changes == 1, "INSERT: one row in order_items")

            try db.execute("INSERT INTO order_items (order_id, product, qty) VALUES (1, 'Orange', 3);")
            #expect(db.changes == 1, "INSERT: one row in order_items")

            try db.execute("UPDATE order_items SET qty = 10 WHERE order_id = 1;")
            #expect(db.changes == 2, "UPDATE: two rows in order_items")

            try db.execute("DELETE FROM order_items WHERE order_id = 1;")
            #expect(db.changes == 2, "DELETE: two rows in order_items")

            try db.execute("SELECT * FROM orders;")
            #expect(db.changes == 2, "SELECT does not reset the counter")
        }

        @Test func totalChanges() throws {
            try db.execute("INSERT INTO orders (customer) VALUES ('Bob');")
            #expect(db.totalChanges == 1, "INSERT: one row in orders")

            try db.execute("INSERT INTO order_items (order_id, product, qty) VALUES (1, 'Apple', 3);")
            #expect(db.totalChanges == 2, "INSERT: one row in order_items")

            try db.execute("INSERT INTO order_items (order_id, product, qty) VALUES (1, 'Orange', 3);")
            #expect(db.totalChanges == 3, "INSERT: one row in order_items")

            try db.execute("UPDATE order_items SET qty = 10 WHERE order_id = 1;")
            #expect(db.totalChanges == 5, "UPDATE: two rows in order_items")

            try db.execute("DELETE FROM order_items WHERE order_id = 1;")
            #expect(db.totalChanges == 7, "DELETE: two rows in order_items")

            try db.execute("SELECT * FROM orders;")
            #expect(db.totalChanges == 7, "SELECT does not change the counter")
        }

        @Test func preparedStatements() throws {
            let insert = try db.prepare("INSERT INTO orders (customer) VALUES (?);")

            try insert.bind(parameters: "Bob").execute()
            #expect(db.lastInsertRowId == 1, "orders.id of 'Bob'")
            #expect(db.changes == 1, "INSERT: one row in orders")
            #expect(db.totalChanges == 1, "after the first execution")

            try insert.bind(parameters: "Alice").execute()
            #expect(db.lastInsertRowId == 2, "orders.id of 'Alice'")
            #expect(db.changes == 1, "INSERT: one row in orders")
            #expect(db.totalChanges == 2, "after the second execution")
        }
    }
}

private extension Database {
    static func orders() throws(DatabaseError) -> Database {
        let db = try Database.open(at: ":memory:", options: [.readwrite, .memory, .extendedResultCode])
        try db.execute(ordersSchema)
        return db
    }
}

private let ordersSchema =
    """
    CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer TEXT NOT NULL
    );
    CREATE TABLE order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        product TEXT NOT NULL,
        qty INTEGER NOT NULL
    );
    """
