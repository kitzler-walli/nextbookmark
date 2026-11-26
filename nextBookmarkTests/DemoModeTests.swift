//
//  DemoModeTests.swift
//  nextBookmarkTests
//
//  Demo mode must work fully offline: the sample data, its folder tree,
//  creating/editing/deleting, and the hand-off to BookmarksStore.
//

import XCTest
@testable import nextBookmark

final class DemoModeTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!
    private var savedDefaults: UserDefaults?

    override func setUp() {
        super.setUp()
        suiteName = "DemoModeTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        savedDefaults = DemoMode.defaults
        DemoMode.defaults = defaults
    }

    override func tearDown() {
        DemoMode.defaults = savedDefaults
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testStartAndStop() {
        XCTAssertFalse(DemoMode.isActive)
        DemoMode.start()
        XCTAssertTrue(DemoMode.isActive)
        DemoBackend(defaults: defaults).create(url: "https://new.example.com", title: "New", tags: [], folders: [])
        DemoMode.stop()
        XCTAssertFalse(DemoMode.isActive)
        XCTAssertNil(defaults.data(forKey: DemoMode.dataKey), "leaving the demo discards its changes")
    }

    func testSeedHasFoldersBookmarksAndTags() {
        let backend = DemoBackend(defaults: defaults)
        let folders = backend.folders()
        XCTAssertGreaterThanOrEqual(folders.count, 4)
        XCTAssertTrue(folders.contains { $0.parent_folder_id != DemoBackend.rootId }, "has a nested folder")
        let bookmarks = backend.allBookmarks()
        XCTAssertGreaterThanOrEqual(bookmarks.count, 10)
        XCTAssertTrue(bookmarks.contains { !$0.tags.isEmpty })
        XCTAssertFalse(backend.bookmarks(inFolder: DemoBackend.rootId).isEmpty, "root has bookmarks too")
        for bookmark in bookmarks {
            let host = URL(string: bookmark.url)?.host ?? ""
            XCTAssertTrue(host.hasSuffix("example.com") || host.hasSuffix("example.org") || host.hasSuffix("example.net"),
                          "sample data uses reserved example domains only: \(bookmark.url)")
        }
    }

    func testCreateUpdateDeletePersist() {
        let backend = DemoBackend(defaults: defaults)
        let created = backend.create(url: "https://shop.example.com", title: "", tags: ["shopping"], folders: [])
        XCTAssertEqual(created.title, "https://shop.example.com", "empty title falls back to the URL")
        XCTAssertEqual(created.folder_ids, [DemoBackend.rootId], "no folder means the root")

        let reloaded = DemoBackend(defaults: defaults)
        XCTAssertTrue(reloaded.allBookmarks().contains { $0.id == created.id }, "persists across instances (app ↔ extension)")

        let updated = reloaded.update(id: created.id, url: "https://shop.example.com/cart", title: "Cart", tags: [], folders: [3])
        XCTAssertEqual(updated?.title, "Cart")
        XCTAssertTrue(reloaded.bookmarks(inFolder: 3).contains { $0.id == created.id })
        XCTAssertNil(reloaded.update(id: 99999, url: "x", title: "x", tags: [], folders: []))

        reloaded.delete(id: created.id)
        XCTAssertFalse(DemoBackend(defaults: defaults).allBookmarks().contains { $0.id == created.id })
    }

    func testCreatedIdsAreUnique() {
        let backend = DemoBackend(defaults: defaults)
        let a = backend.create(url: "https://a.example.com", title: "A", tags: [], folders: [])
        let b = backend.create(url: "https://b.example.com", title: "B", tags: [], folders: [])
        XCTAssertNotEqual(a.id, b.id)
        XCTAssertFalse(DemoBackend.seed.bookmarks.contains { $0.id == a.id || $0.id == b.id })
    }

    func testFactoryPicksDemoClientOnlyInDemoMode() {
        XCTAssertTrue(BookmarksClientFactory.make() is CallNextcloud)
        DemoMode.start()
        XCTAssertTrue(BookmarksClientFactory.make() is DemoBookmarksClient)
        DemoMode.stop()
        XCTAssertTrue(BookmarksClientFactory.make() is CallNextcloud)
    }

    func testStoreLoadsDemoDataOffline() {
        let client = DemoBookmarksClient(backend: DemoBackend(defaults: defaults))
        let store = BookmarksStore()
        let loaded = expectation(description: "refresh finished")
        store.performFullRefresh(client: client) { loaded.fulfill() }
        wait(for: [loaded], timeout: 1)

        XCTAssertFalse(store.isRefreshing)
        XCTAssertEqual(store.allBookmarks.count, DemoBackend.seed.bookmarks.count)
        XCTAssertTrue(store.subfolders.contains { $0.title == "Work" })
        XCTAssertFalse(store.currentRoot.books.isEmpty)

        let work = store.folders.first { $0.title == "Work" }!
        store.openFolder(work, client: client)
        XCTAssertEqual(store.currentRoot.books.count, 2)
        XCTAssertTrue(store.subfolders.contains { $0.title == "Projects" })

        XCTAssertFalse(store.filteredBookmarks(searchText: "strudel").isEmpty, "search covers all demo bookmarks")
    }

    func testStoreCreateAndDeleteInDemo() {
        let backend = DemoBackend(defaults: defaults)
        let client = DemoBookmarksClient(backend: backend)
        let store = BookmarksStore()
        let created = expectation(description: "created")
        store.createBookmark(url: "https://notes.example.org", title: "Notes", tags: ["demo"], folders: [-1], client: client) { ok in
            XCTAssertTrue(ok)
            created.fulfill()
        }
        wait(for: [created], timeout: 1)
        let notes = store.allBookmarks.first { $0.title == "Notes" }
        XCTAssertNotNil(notes)

        store.delete(notes!, client: client)
        XCTAssertFalse(store.allBookmarks.contains { $0.title == "Notes" })
        XCTAssertFalse(backend.allBookmarks().contains { $0.title == "Notes" })
    }
}
