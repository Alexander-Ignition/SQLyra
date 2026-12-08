// snippet.hide
import SQLyra

let database = try Database.open(at: ":memory:", options: [.readwrite, .memory])
try database.execute(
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
)

// snippet.show
// The rowid of the most recent successful `INSERT`
try database.execute("INSERT INTO orders (customer) VALUES ('Bob');")
assert(database.lastInsertRowId == 1)  // orders.id

try database.execute("INSERT INTO order_items (order_id, product, qty) VALUES (1, 'Apple', 3);")
assert(database.lastInsertRowId == 1)  // order_items.id

try database.execute("INSERT INTO order_items (order_id, product, qty) VALUES (1, 'Orange', 3);")
assert(database.lastInsertRowId == 2)  // order_items.id

// Rows modified by the most recent `INSERT`, `UPDATE` or `DELETE`
try database.execute("UPDATE order_items SET qty = 10 WHERE order_id = 1;")
assert(database.lastInsertRowId == 2)  // `UPDATE` or `DELETE` do not change it
assert(database.changes == 2)  // two rows in order_items

// Rows modified since the database connection was opened
assert(database.totalChanges == 5)
