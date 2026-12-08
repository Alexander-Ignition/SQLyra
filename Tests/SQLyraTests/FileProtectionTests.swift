#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS)
import Foundation
import SQLite3
import SQLyra
import Testing

struct FileProtectionTests {
    typealias Options = Database.OpenOptions

    @Test func options() {
        let complete = Options.fileProtectionComplete.rawValue
        let completeUnlessOpen = Options.fileProtectionCompleteUnlessOpen.rawValue
        let firstUserAuth = Options.fileProtectionCompleteUntilFirstUserAuthentication.rawValue

        #expect(complete == SQLITE_OPEN_FILEPROTECTION_COMPLETE)
        #expect(completeUnlessOpen == SQLITE_OPEN_FILEPROTECTION_COMPLETEUNLESSOPEN)
        #expect(firstUserAuth == SQLITE_OPEN_FILEPROTECTION_COMPLETEUNTILFIRSTUSERAUTHENTICATION)
    }

    @Test(
        .temporaryDirectory,
        arguments: [
            (Options.fileProtectionComplete, URLFileProtection.complete),
            (.fileProtectionCompleteUnlessOpen, .completeUnlessOpen),
            (.fileProtectionCompleteUntilFirstUserAuthentication, .completeUntilFirstUserAuthentication),
        ]
    )
    func open(options: Database.OpenOptions, expected: URLFileProtection) throws {
        let directory = try #require(Test.temporaryDirectory)
        let url = directory.appendingPathComponent("db.sqlite")
        _ = try Database.open(at: url.path, options: [.create, .readwrite, options])

        let fileProtection = try url.resourceValues(forKeys: [.fileProtectionKey]).fileProtection
        withKnownIssue(
            "File protection classes are ignored on iOS Simulator and virtualized CI runners",
            isIntermittent: true
        ) {
            #expect(fileProtection == expected)
        } when: {
            !isFileProtectionSupported
        }
    }
}

private let isFileProtectionSupported: Bool = {
    #if targetEnvironment(simulator)
    return false
    #else
    let probeURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: probeURL) }
    guard
        FileManager.default.createFile(
            atPath: probeURL.path,
            contents: nil,
            attributes: [.protectionKey: FileProtectionType.complete]
        )
    else {
        return false
    }
    return (try? probeURL.resourceValues(forKeys: [.fileProtectionKey]))?.fileProtection == .complete
    #endif
}()

#endif
