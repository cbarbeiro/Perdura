import Foundation
import Observation

/// The user's purchases and areas, kept in step with the files.
///
/// Every change is written first and shown second: when the disk refuses a change, what is on the
/// screen is still what is stored.
@MainActor
@Observable
final class Library {
    enum State: Equatable {
        /// Not read yet: the app is still locked.
        case waiting
        case ready
        case failed(Failure)
    }

    enum Failure: Equatable {
        case unreadable
        case newerVersion
    }

    enum Problem: Error {
        case notOpen
    }

    private(set) var state = State.waiting
    private(set) var areas: [Area] = []
    private(set) var purchases: [Purchase] = []

    let files: LibraryFiles

    init(files: LibraryFiles) {
        self.files = files
    }

    /// Everything stored, apart from the photos.
    var contents: LibraryContents {
        LibraryContents(areas: areas, purchases: purchases)
    }

    // MARK: - Reading

    /// Reads the files when the app is first unlocked.
    ///
    /// Not again after a failure: the user may be restoring a backup from the failure screen, and
    /// reading again deletes what has been put together so far. There, "Try again" calls `load()`.
    func open() {
        guard state == .waiting else { return }
        load()
    }

    /// Reads the files, once. After a failure it can be called again.
    func load() {
        guard state != .ready else { return }
        do {
            try files.finishInterruptedRestore()
            if let stored = try files.load() {
                show(stored)
                files.deletePhotos(except: Set(stored.photoIDs))
            } else {
                show(LibraryContents(areas: Area.starters(), purchases: []))
            }
            state = .ready
        } catch LibraryFiles.Problem.newerVersion {
            state = .failed(.newerVersion)
        } catch {
            state = .failed(.unreadable)
        }
    }

    func purchase(_ id: UUID) -> Purchase? {
        purchases.first { $0.id == id }
    }

    func area(_ id: UUID?) -> Area? {
        areas.first { $0.id == id }
    }

    /// The name the user last gave to the shop with this tax number.
    func shopName(taxID: String) -> String? {
        purchases
            .filter { $0.shopTaxID == taxID && !$0.shop.isEmpty }
            .max { $0.addedAt < $1.addedAt }?
            .shop
    }

    // MARK: - Purchases

    /// Adds a purchase or saves its changes, with any new photos.
    func save(_ purchase: Purchase, adding newPhotos: [Data] = []) throws {
        var updated = purchase
        var written: [UUID] = []
        do {
            for photo in newPhotos {
                written.append(try files.savePhoto(photo))
            }
            updated.photoIDs += written

            var changed = purchases
            if let index = changed.firstIndex(where: { $0.id == updated.id }) {
                changed[index] = updated
            } else {
                changed.append(updated)
            }
            try store(purchases: changed)
        } catch {
            written.forEach { files.deletePhoto($0) }
            throw error
        }
    }

    func delete(_ id: UUID) throws {
        try store(purchases: purchases.filter { $0.id != id })
    }

    // MARK: - Areas

    /// Adds an area or saves its changes.
    func save(_ area: Area) throws {
        var changed = areas
        if let index = changed.firstIndex(where: { $0.id == area.id }) {
            changed[index] = area
        } else {
            changed.append(area)
        }
        try store(areas: changed)
    }

    /// Deletes an area. Its purchases stay, without an area.
    func deleteArea(_ id: UUID) throws {
        var changed = purchases
        for index in changed.indices where changed[index].areaID == id {
            changed[index].areaID = nil
        }
        try store(areas: areas.filter { $0.id != id }, purchases: changed)
    }

    /// Puts the areas in a new order.
    func reorderAreas(_ areas: [Area]) throws {
        try store(areas: areas)
    }

    // MARK: - Restoring

    /// Puts the restored library, already staged, in the place of this one.
    ///
    /// The files are read again even after a failure. If this library is still set aside then, that
    /// brings it back, or refuses every change while it cannot: a save in between would make a new
    /// library, and the one set aside would be deleted as a leftover.
    func replaceWithStaging() throws {
        defer {
            state = .waiting
            load()
        }
        try files.replaceWithStaging()
    }

    // MARK: - Writing

    /// Writes the change, then shows it and deletes the photos it left without a purchase.
    ///
    /// Nothing is written over a library that was not read: what is in it would be lost.
    private func store(areas: [Area]? = nil, purchases: [Purchase]? = nil) throws {
        guard state == .ready else { throw Problem.notOpen }
        let earlier = Set(contents.photoIDs)
        let changed = LibraryContents(areas: areas ?? self.areas, purchases: purchases ?? self.purchases)
        try files.save(changed)
        show(changed)
        earlier.subtracting(changed.photoIDs).forEach { files.deletePhoto($0) }
    }

    private func show(_ contents: LibraryContents) {
        areas = contents.areas
        purchases = contents.purchases
    }
}
