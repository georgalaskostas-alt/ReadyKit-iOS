import Foundation
import SwiftData

@main
struct MigrationChecks {
    @MainActor static func main() throws {
        let storeURL = URL(fileURLWithPath: CommandLine.arguments[1])
        let schema = Schema([EmergencyItem.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: storeURL)])
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let stableID = UUID(uuidString: "6A20A570-8CDF-4B77-966B-8EA944886BDA")!
        let photo = Data(repeating: 42, count: 200_000)
        #if LEGACY_STORE
        let item = EmergencyItem(name: "Παλαιό απόθεμα", category: .water, quantity: 24,
            expirationDate: Date(timeIntervalSince1970: 2_000_000_000), notes: "Διατήρηση σημειώσεων", barcode: "5200000000000", photoData: photo, litersPerUnit: 1.5)
        item.id = stableID
        context.insert(item)
        try context.save()
        print("Legacy disk fixture saved")
        #else
        let items = try context.fetch(FetchDescriptor<EmergencyItem>())
        precondition(items.count == 1, "Inventory count must survive migration")
        let item = items[0]
        precondition(item.id == stableID && item.name == "Παλαιό απόθεμα", "Identity/name preserved")
        precondition(item.quantity == 24 && item.litersPerUnit == 1.5, "Quantities preserved")
        precondition(item.photoData == photo, "External photo bytes preserved")
        precondition(item.expirationDate == Date(timeIntervalSince1970: 2_000_000_000), "Expiry preserved")
        precondition(item.notes == "Διατήρηση σημειώσεων" && item.barcode == "5200000000000", "Details preserved")
        precondition(item.requiresCookingRaw == nil && item.requiresRefrigerationRaw == nil && item.allergenNotes == nil, "New fields remain unknown")
        try context.save()
        print("Passed 7 legacy disk migration checks")
        #endif
    }
}
