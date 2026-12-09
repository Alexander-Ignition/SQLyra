// snippet.hide
import Foundation

#if canImport(TabularData)
// snippet.show
import SQLyra
import TabularData

let database = try Database.open(at: ":memory:", options: [.memory, .readwrite])
try database.execute(
    "CREATE TABLE contacts (id INT, name TEXT, rating REAL, image BLOB);"
)
try database.execute(
    "INSERT INTO contacts VALUES (1, 'Paul', 2.5, x'313233'), (2, 'John', NULL, NULL);"
)

// A query result becomes a data frame that can print a table.
var df = try database.prepare("SELECT * FROM contacts;").dataFrame()
print(df)
// ┏━━━┳━━━━━━━┳━━━━━━━┳━━━━━━━━┳━━━━━━━━━┓
// ┃   ┃ id    ┃ name  ┃ rating ┃ image   ┃
// ┃   ┃ <Any> ┃ <Any> ┃ <Any>  ┃ <Any>   ┃
// ┡━━━╇━━━━━━━╇━━━━━━━╇━━━━━━━━╇━━━━━━━━━┩
// │ 0 │ 1     │ Paul  │ 2.5    │ 3 bytes │
// │ 1 │ 2     │ John  │ nil    │ nil     │
// └───┴───────┴───────┴────────┴─────────┘
// 2 rows, 4 columns

// SQLite is weakly typed: columns are `Any` and values are kept as they are — change a column type when you know it.
df.transformColumn("id") { (value: Any?) in value as? Int ?? 0 }
df.transformColumn("name") { (value: Any?) in value as? String ?? "" }
df.transformColumn("rating") { (value: Any?) in value as? Double ?? 0 }
df.transformColumn("image") { (value: Any?) -> Data? in value as? Data }
print(df)
// ┏━━━┳━━━━━━━┳━━━━━━━━━━┳━━━━━━━━━━┳━━━━━━━━━┓
// ┃   ┃ id    ┃ name     ┃ rating   ┃ image   ┃
// ┃   ┃ <Int> ┃ <String> ┃ <Double> ┃ <Data>  ┃
// ┡━━━╇━━━━━━━╇━━━━━━━━━━╇━━━━━━━━━━╇━━━━━━━━━┩
// │ 0 │     1 │ Paul     │      2,5 │ 3 bytes │
// │ 1 │     2 │ John     │      0,0 │ nil     │
// └───┴───────┴──────────┴──────────┴─────────┘
// 2 rows, 4 columns
// snippet.hide
#endif  // TabularData
