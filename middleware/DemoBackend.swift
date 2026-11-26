//
//  DemoBackend.swift
//  nextBookmark
//
//  Demo mode: a set of fictional sample bookmarks that live only on the
//  device, so the app (and the Share Extension) can be tried without a
//  Nextcloud server — for curious users and for App Review. Nothing in demo
//  mode touches the network or the Keychain. The demo data sits in the
//  shared App Group defaults so bookmarks saved from the Share Extension
//  show up in the app.
//

import Foundation

enum DemoMode {
    static let activeKey = "demoModeActive"
    static let dataKey = "demoModeData"

    /// Swappable so unit tests can use their own suite.
    static var defaults: UserDefaults? = UserDefaults(suiteName: SharedUserDefaults.suiteName)

    static var isActive: Bool { defaults?.bool(forKey: activeKey) ?? false }

    /// Starts the demo with a fresh copy of the sample bookmarks.
    static func start() {
        DemoBackend().reset()
        defaults?.set(true, forKey: activeKey)
    }

    /// Leaves the demo and discards everything changed in it.
    static func stop() {
        defaults?.set(false, forKey: activeKey)
        defaults?.removeObject(forKey: dataKey)
    }
}

/// The demo's "server": folders and bookmarks persisted as JSON.
final class DemoBackend {
    struct StoredFolder: Codable, Equatable {
        let id: Int
        let title: String
        let parent: Int
    }

    struct StoredBookmark: Codable, Equatable {
        let id: Int
        var title: String
        var url: String
        var tags: [String]
        var folders: [Int]
    }

    struct State: Codable, Equatable {
        var folders: [StoredFolder]
        var bookmarks: [StoredBookmark]
        var nextId: Int
    }

    /// Nextcloud Bookmarks' id for the root folder.
    static let rootId = -1

    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = DemoMode.defaults) {
        self.defaults = defaults
    }

    // MARK: Reading

    func folders() -> [Folder] {
        load().folders.map { Folder(id: $0.id, title: $0.title, parent_folder_id: $0.parent, books: []) }
    }

    func allBookmarks() -> [Bookmark] {
        load().bookmarks.map(Self.bookmark)
    }

    func bookmarks(inFolder folderId: Int) -> [Bookmark] {
        load().bookmarks.filter { $0.folders.contains(folderId) }.map(Self.bookmark)
    }

    // MARK: Writing

    @discardableResult
    func create(url: String, title: String, tags: [String], folders: [Int]) -> Bookmark {
        var state = load()
        let stored = StoredBookmark(id: state.nextId, title: title.isEmpty ? url : title, url: url,
                                    tags: tags, folders: folders.isEmpty ? [Self.rootId] : folders)
        state.bookmarks.append(stored)
        state.nextId += 1
        save(state)
        return Self.bookmark(stored)
    }

    @discardableResult
    func update(id: Int, url: String, title: String, tags: [String], folders: [Int]) -> Bookmark? {
        var state = load()
        guard let index = state.bookmarks.firstIndex(where: { $0.id == id }) else { return nil }
        state.bookmarks[index].url = url
        state.bookmarks[index].title = title.isEmpty ? url : title
        state.bookmarks[index].tags = tags
        state.bookmarks[index].folders = folders.isEmpty ? [Self.rootId] : folders
        save(state)
        return Self.bookmark(state.bookmarks[index])
    }

    func delete(id: Int) {
        var state = load()
        state.bookmarks.removeAll { $0.id == id }
        save(state)
    }

    func reset() {
        save(Self.seed)
    }

    // MARK: Storage

    private func load() -> State {
        guard let data = defaults?.data(forKey: DemoMode.dataKey),
              let state = try? JSONDecoder().decode(State.self, from: data) else { return Self.seed }
        return state
    }

    private func save(_ state: State) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults?.set(data, forKey: DemoMode.dataKey)
    }

    private static func bookmark(_ stored: StoredBookmark) -> Bookmark {
        Bookmark(id: stored.id, title: stored.title, url: stored.url, tags: stored.tags, folder_ids: stored.folders)
    }

    // MARK: Sample data (all fictional; example.com/.org/.net are reserved for examples)

    static let seed = State(
        folders: [
            StoredFolder(id: 1, title: "Work", parent: rootId),
            StoredFolder(id: 2, title: "Projects", parent: 1),
            StoredFolder(id: 3, title: "Recipes", parent: rootId),
            StoredFolder(id: 4, title: "Reading List", parent: rootId),
            StoredFolder(id: 5, title: "Travel", parent: rootId),
        ],
        bookmarks: [
            StoredBookmark(id: 101, title: "Team Wiki", url: "https://wiki.example.com", tags: ["work", "docs"], folders: [1]),
            StoredBookmark(id: 102, title: "Release Checklist", url: "https://wiki.example.com/release-checklist", tags: ["work"], folders: [1]),
            StoredBookmark(id: 103, title: "Garden Planner – Roadmap", url: "https://garden-planner.example.org/roadmap", tags: ["project", "planning"], folders: [2]),
            StoredBookmark(id: 104, title: "Weather Station Docs", url: "https://docs.example.net/weather-station", tags: ["project", "hardware"], folders: [2]),
            StoredBookmark(id: 105, title: "Sourdough Bread", url: "https://recipes.example.com/sourdough", tags: ["baking"], folders: [3]),
            StoredBookmark(id: 106, title: "Apple Strudel", url: "https://recipes.example.com/apple-strudel", tags: ["baking", "dessert"], folders: [3]),
            StoredBookmark(id: 107, title: "Lentil Soup", url: "https://recipes.example.com/lentil-soup", tags: ["quick", "vegetarian"], folders: [3]),
            StoredBookmark(id: 108, title: "A Short History of Bookmarks", url: "https://blog.example.org/history-of-bookmarks", tags: ["reading"], folders: [4]),
            StoredBookmark(id: 109, title: "Writing Clear Documentation", url: "https://blog.example.org/clear-docs", tags: ["reading", "docs"], folders: [4]),
            StoredBookmark(id: 110, title: "Alpine Hiking Trails", url: "https://travel.example.net/alpine-trails", tags: ["hiking", "summer"], folders: [5]),
            StoredBookmark(id: 111, title: "Train Timetables", url: "https://travel.example.net/timetables", tags: ["travel"], folders: [5]),
            StoredBookmark(id: 112, title: "Example Domain", url: "https://example.com", tags: [], folders: [rootId]),
        ],
        nextId: 200
    )
}
