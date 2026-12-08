// snippet.hide
#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS)

import Foundation

// snippet.show
import SQLyra

// snippet.hide
let fileManager = FileManager.default
if !fileManager.currentDirectoryPath.hasSuffix("Snippets") {
    precondition(fileManager.changeCurrentDirectoryPath("Snippets/"), "couldn't change directory")
}
let filenames = ["medical.db", "profile.db", "cache.db"]
filenames.forEach { try? fileManager.removeItem(atPath: $0) }
defer {
    filenames.forEach { try? fileManager.removeItem(atPath: $0) }
}

// snippet.show
let medical = try Database.open(
    at: "medical.db",
    options: [.create, .readwrite, .fileProtectionComplete]
)
try medical.execute("CREATE TABLE patients (id INT PRIMARY KEY NOT NULL, name TEXT);")

let profile = try Database.open(
    at: "profile.db",
    options: [.create, .readwrite, .fileProtectionCompleteUntilFirstUserAuthentication]
)
try profile.execute("CREATE TABLE profiles (id INT PRIMARY KEY NOT NULL, name TEXT);")

let cache = try Database.open(
    at: "cache.db",
    options: [.create, .readwrite, .fileProtectionCompleteUnlessOpen]
)
try cache.execute("CREATE TABLE images (id INT PRIMARY KEY NOT NULL, data BLOB);")

// snippet.hide
#endif
