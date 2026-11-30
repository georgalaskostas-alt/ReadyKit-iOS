import Foundation

/// Portable format; independent of the SwiftData schema. Never silently drops a field.
struct InventoryBackup: Codable {
    static let maximumBytes = 100_000_000
    var format = "ReadyKitBackup"
    var version = 1
    var createdAt = Date()
    var items: [BackupItem]
    var settings: BackupSettings?

    func validated() throws -> InventoryBackup {
        guard format == "ReadyKitBackup", version == 1 else { throw BackupError.unsupportedVersion }
        guard items.count <= 10_000, Set(items.map(\.id)).count == items.count else { throw BackupError.invalidContents }
        var estimatedBytes = 0
        for item in items {
            try item.validate()
            estimatedBytes += (item.photoData?.count ?? 0) * 4 / 3
            estimatedBytes += [item.name, item.unit, item.storageLocation, item.notes, item.barcode, item.allergenNotes ?? ""].reduce(0) { $0 + $1.utf8.count * 6 } + 2_000
            guard estimatedBytes <= Self.maximumBytes else { throw BackupError.tooLarge }
        }
        if let settings { try settings.validate() }
        return self
    }
    func encoded() throws -> Data {
        _ = try validated()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(self)
        guard data.count <= Self.maximumBytes else { throw BackupError.tooLarge }
        return data
    }
    static func decode(_ data: Data) throws -> InventoryBackup {
        guard data.count <= maximumBytes else { throw BackupError.tooLarge }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let result: InventoryBackup
        do { result = try decoder.decode(Self.self, from: data) }
        catch { throw BackupError.invalidContents }
        return try result.validated()
    }
    func newItems(existingIDs: Set<UUID>) -> [BackupItem] {
        items.filter { !existingIDs.contains($0.id) }
    }
}

struct BackupSettings: Codable {
    var people: Int
    var days: Int
    var language: String
    var householdJSON: String?
    var children: Bool
    var pets: Bool
    var medication: Bool
    var actions: String
    func validate() throws {
        guard (1...12).contains(people), [3,7,14,30,60,90,180,270,365].contains(days),
              ["el", "en"].contains(language), actions.count <= 10_000 else { throw BackupError.invalidContents }
        if let householdJSON, !householdJSON.isEmpty {
            guard householdJSON.utf8.count <= 100_000, let profile = HouseholdProfile.decode(householdJSON), profile.isValid else { throw BackupError.invalidContents }
        }
    }
}

struct BackupItem: Codable {
    var id: UUID
    var name: String
    var categoryRaw: String
    var quantity: Int
    var unit: String
    var expirationDate: Date?
    var storageLocation: String
    var notes: String
    var barcode: String
    var photoData: Data?
    var createdAt: Date
    var updatedAt: Date
    var requiresCookingRaw: String?
    var requiresRefrigerationRaw: String?
    var allergenNotes: String?
    var litersPerUnit: Double
    var caloriesPerUnit: Double

    func validate() throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              name.count <= 1_000, unit.count <= 100, storageLocation.count <= 2_000,
              notes.count <= 100_000, barcode.count <= 200, (allergenNotes?.count ?? 0) <= 100_000,
              ItemCategory(rawValue: categoryRaw) != nil,
              (0...1_000_000).contains(quantity),
              litersPerUnit.isFinite, (0...1_000_000).contains(litersPerUnit),
              caloriesPerUnit.isFinite, (0...1_000_000_000).contains(caloriesPerUnit),
              (photoData?.count ?? 0) <= 20_000_000,
              [nil, "unknown", "yes", "no"].contains(requiresCookingRaw),
              [nil, "unknown", "yes", "no"].contains(requiresRefrigerationRaw) else { throw BackupError.invalidContents }
    }
}

enum BackupError: Error {
    case tooLarge, unsupportedVersion, invalidContents
    func message(greek: Bool) -> String {
        switch self {
        case .tooLarge: return greek ? "Το αρχείο υπερβαίνει το όριο των 100 MB." : "The file exceeds the 100 MB limit."
        case .unsupportedVersion: return greek ? "Η έκδοση του backup δεν υποστηρίζεται. Δεν άλλαξαν δεδομένα." : "Unsupported backup version. No data was changed."
        case .invalidContents: return greek ? "Το αρχείο περιέχει μη έγκυρα ή υπερβολικά μεγάλα πεδία. Δεν έγινε εισαγωγή." : "The file contains invalid or oversized fields. Nothing was imported."
        }
    }
}
