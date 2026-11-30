import Foundation
import SwiftData

@main
struct BackupTests {
    @MainActor static func main() throws {
        var checks = 0
        func check(_ condition: Bool, _ message: String) {
            precondition(condition, message); checks += 1
        }
        func rejected(_ action: () throws -> Void, _ message: String) {
            do { try action(); preconditionFailure(message) } catch { checks += 1 }
        }
        let source = EmergencyItem(name: "Νερό", category: .water, quantity: 6, expirationDate: Date(timeIntervalSince1970: 2_000_000_000), notes: "Δοκιμή", barcode: "5200000000000", litersPerUnit: 1.5)
        // Valid one-pixel PNG, kept byte-for-byte across transfer.
        source.photoData = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4//8/AAX+Av4N70a4AAAAAElFTkSuQmCC")!
        source.requiresCookingRaw = "no"
        source.requiresRefrigerationRaw = "no"
        let backup = InventoryBackup(items: [BackupItem(source)])
        let decoded = try InventoryBackup.decode(backup.encoded())
        check(decoded.items[0].id == source.id, "Stable ID")
        check(decoded.items[0].photoData == source.photoData, "Photo bytes roundtrip")
        check(decoded.items[0].expirationDate == source.expirationDate, "Exact expiry roundtrip")
        check(decoded.items[0].notes == "Δοκιμή" && decoded.items[0].litersPerUnit == 1.5, "Unicode and measures")
        check(decoded.settings == nil, "Profile excluded by default")
        check(decoded.newItems(existingIDs: [source.id]).isEmpty, "ID deduplication")
        var depleted = backup; depleted.items[0].quantity = 0
        check(try InventoryBackup.decode(depleted.encoded()).items[0].quantity == 0, "Keep depleted entries")
        var bad = backup
        bad.version = 2
        rejected({ _ = try bad.encoded() }, "Reject future version")
        bad = backup; bad.items.append(bad.items[0])
        rejected({ _ = try bad.encoded() }, "Reject duplicate IDs in file")
        bad = backup; bad.items[0].quantity = -1
        rejected({ _ = try bad.encoded() }, "Reject negative quantity")
        bad = backup; bad.items[0].litersPerUnit = .nan
        rejected({ _ = try bad.encoded() }, "Reject NaN")
        bad = backup; bad.items[0].categoryRaw = "invented"
        rejected({ _ = try bad.encoded() }, "Reject unknown category without dropping it")
        bad = backup; bad.items[0].requiresCookingRaw = "maybe"
        rejected({ _ = try bad.encoded() }, "Reject unknown preparation enum")
        rejected({ _ = try InventoryBackup.decode(Data("{}".utf8)) }, "Reject corrupt file")
        let profile = HouseholdProfile(members: [HouseholdMember()])
        let json = String(data: try JSONEncoder().encode(profile), encoding: .utf8)!
        let settings = BackupSettings(people: 1, days: 30, language: "el", householdJSON: json, children: false, pets: false, medication: false, actions: "water")
        let withProfile = InventoryBackup(items: [], settings: settings)
        check(try InventoryBackup.decode(withProfile.encoded()).settings?.householdJSON == json, "Optional profile roundtrip")
        bad = backup; bad.settings = settings; bad.settings?.people = 0
        rejected({ _ = try bad.encoded() }, "Reject invalid settings before changes")

        let schema = Schema([EmergencyItem.self])
        let destination = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let first = try InventoryBackupStore.restore(decoded, container: destination, restoreSettings: false)
        check(first.added == 1 && first.skipped == 0, "Import into empty store")
        var changed = decoded; changed.items[0].quantity = 99
        let second = try InventoryBackupStore.restore(changed, container: destination, restoreSettings: false)
        check(second.added == 0 && second.skipped == 1, "Repeated import skips existing IDs")
        let records = try ModelContext(destination).fetch(FetchDescriptor<EmergencyItem>())
        check(records.count == 1 && records[0].quantity == 6, "Existing quantity not overwritten")
        check(records[0].photoData == source.photoData && records[0].requiresCookingRaw == "no", "Photo and metadata persisted")
        var invalidPhoto = decoded
        invalidPhoto.items[0].id = UUID()
        invalidPhoto.items[0].photoData = Data("not an image".utf8)
        rejected({ _ = try InventoryBackupStore.restore(invalidPhoto, container: destination, restoreSettings: false) }, "Reject invalid photo")
        check(try ModelContext(destination).fetchCount(FetchDescriptor<EmergencyItem>()) == 1, "Failed import leaves store unchanged")
        print("Passed \(checks) backup checks (including SwiftData restore)")
    }
}
