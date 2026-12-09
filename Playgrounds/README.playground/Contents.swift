/*:
 # 🌌 SQLyra 🎼

 [![Test](https://github.com/Alexander-Ignition/SQLyra/actions/workflows/test.yml/badge.svg)](https://github.com/Alexander-Ignition/SQLyra/actions/workflows/test.yml)
 [![Swift 6.2](https://img.shields.io/badge/swift-6.2-brightgreen.svg?style=flat)](https://developer.apple.com/swift)
 [![GitHub license](https://img.shields.io/badge/license-MIT-lightgrey.svg)](https://github.com/Alexander-Ignition/SQLyra/blob/master/LICENSE)

 Swift SQLite wrapper.

 [Documentation](https://alexander-ignition.github.io/SQLyra/documentation/sqlyra/)

 > this readme file is available as Xcode playground in Playgrounds/README.playground

 ## Open

 Create database in memory for reading and writing.
 */
import SQLyra

let database = try Database.open(
    at: "new.db",
    options: [.readwrite, .memory]
)
/*:
 ## Create table

 Create table for contacts with fields `id` and `name`.
 */
let sql = """
    CREATE TABLE contacts(
        id INT PRIMARY KEY NOT NULL,
        name TEXT
    );
    """
try database.execute(sql)
/*:
 ## Insert

 Insert new contacts Paul and John.
 */
let insert = try database.prepare("INSERT INTO contacts (id, name) VALUES (?, ?);")
try insert.bind(parameters: 1, "Paul").execute()
try insert.bind(parameters: 2, "John").execute()
/*:
 ## Select

 Select all contacts from database.
 */
struct Contact: Codable {
    let id: Int
    let name: String?
}

let select = try database.prepare("SELECT * FROM contacts;")
let contacts = try select.array(Contact.self)
print(contacts)
/*:
 ## DataFrame

 The [DataFrame](https://developer.apple.com/documentation/tabulardata/dataframe) from the [TabularData](https://developer.apple.com/documentation/tabulardata) framework is supported.

 It can help to print the table.

 Column types are `Any`, because SQLite is weakly typed: a declared column type is just an affinity suggesting a conversion, one result column can mix storage classes in its rows, and an expression has no declared type at all. Values are kept unchanged — `Int`, `Double`, `String`, `Data`, or `nil` for `NULL` — and you change the type of a column when you know it, for example with `DataFrame.transformColumn`.
 */
let df = try select.dataFrame()
print(df)
/*:
 ```
 ┏━━━┳━━━━━━━┳━━━━━━━┓
 ┃   ┃ id    ┃ name  ┃
 ┃   ┃ <Any> ┃ <Any> ┃
 ┡━━━╇━━━━━━━╇━━━━━━━┩
 │ 0 │ 1     │ Paul  │
 │ 1 │ 2     │ John  │
 └───┴───────┴───────┘
 ```
 */
var typed = df
typed.transformColumn("id") { (value: Any?) in value as? Int }
typed.transformColumn("name") { (value: Any?) in value as? String ?? "" }
print(typed)
/*:
 ```
 ┏━━━┳━━━━━━━┳━━━━━━━━━━┓
 ┃   ┃ id    ┃ name     ┃
 ┃   ┃ <Int> ┃ <String> ┃
 ┡━━━╇━━━━━━━╇━━━━━━━━━━┩
 │ 0 │     1 │ Paul     │
 │ 1 │     2 │ John     │
 └───┴───────┴──────────┘
 ```
 ## License

 MIT
 */
