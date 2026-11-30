import Foundation
import SwiftData
import ImageIO

extension BackupItem {
    init(_ item: EmergencyItem) {
        id = item.id; name = item.name; categoryRaw = item.categoryRaw
        quantity = item.quantity; unit = item.unit; expirationDate = item.expirationDate
        storageLocation = item.storageLocation; notes = item.notes; barcode = item.barcode
        photoData = item.photoData; createdAt = item.createdAt; updatedAt = item.updatedAt
        requiresCookingRaw = item.requiresCookingRaw; requiresRefrigerationRaw = item.requiresRefrigerationRaw
        allergenNotes = item.allergenNotes; litersPerUnit = item.litersPerUnit; caloriesPerUnit = item.caloriesPerUnit
    }
    func makeItem() -> EmergencyItem {
        let item = EmergencyItem(name: name, category: ItemCategory(rawValue: categoryRaw) ?? .other,
            quantity: quantity, unit: unit, expirationDate: expirationDate, storageLocation: storageLocation,
            notes: notes, barcode: barcode, photoData: photoData, litersPerUnit: litersPerUnit, caloriesPerUnit: caloriesPerUnit)
        item.id = id; item.createdAt = createdAt; item.updatedAt = updatedAt
        item.requiresCookingRaw = requiresCookingRaw; item.requiresRefrigerationRaw = requiresRefrigerationRaw
        item.allergenNotes = allergenNotes
        return item
    }
}

@MainActor
enum InventoryBackupStore {
    static func snapshot(context: ModelContext, includeSettings: Bool) throws -> InventoryBackup {
        // Propagate fetch/save errors instead of exporting a misleading empty inventory.
        try context.save()
        let items = try context.fetch(FetchDescriptor<EmergencyItem>())
        let defaults = UserDefaults.standard
        let settings = includeSettings ? BackupSettings(
            people: defaults.object(forKey: "protectedPeople") as? Int ?? 4,
            days: defaults.object(forKey: "targetDays") as? Int ?? 90,
            language: defaults.string(forKey: "appLanguage") ?? "el",
            householdJSON: defaults.string(forKey: "householdProfileV1"),
            children: defaults.bool(forKey: "coachChildren"), pets: defaults.bool(forKey: "coachPets"),
            medication: defaults.bool(forKey: "coachMedication"), actions: defaults.string(forKey: "coachActions") ?? "") : nil
        return InventoryBackup(items: items.map(BackupItem.init), settings: settings)
    }

    static func restore(_ backup: InventoryBackup, container: ModelContainer, restoreSettings: Bool) throws -> (added: Int, skipped: Int) {
        _ = try backup.validated()
        // Isolated transaction: failure never rolls back unrelated UI edits.
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let existing = try context.fetch(FetchDescriptor<EmergencyItem>())
        let incoming = backup.newItems(existingIDs: Set(existing.map(\.id)))
        for record in incoming {
            if let data = record.photoData {
                guard let image = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(image) > 0,
                      let properties = CGImageSourceCopyPropertiesAtIndex(image, 0, nil) as? [CFString: Any],
                      let width = properties[kCGImagePropertyPixelWidth] as? NSNumber,
                      let height = properties[kCGImagePropertyPixelHeight] as? NSNumber,
                      width.doubleValue > 0, height.doubleValue > 0,
                      width.doubleValue * height.doubleValue <= 100_000_000,
                      CGImageSourceCreateThumbnailAtIndex(image, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 1024] as CFDictionary) != nil
                else { throw BackupError.invalidContents }
            }
        }
        do {
            for record in incoming { context.insert(record.makeItem()) }
            try context.save()
        } catch { context.rollback(); throw error }
        // Preferences are deliberately restored only after the inventory transaction succeeds.
        if restoreSettings, let settings = backup.settings {
            let defaults = UserDefaults.standard
            defaults.set(settings.people, forKey: "protectedPeople")
            defaults.set(settings.days, forKey: "targetDays")
            defaults.set(settings.language, forKey: "appLanguage")
            defaults.set(settings.householdJSON ?? "", forKey: "householdProfileV1")
            defaults.set(settings.children, forKey: "coachChildren")
            defaults.set(settings.pets, forKey: "coachPets")
            defaults.set(settings.medication, forKey: "coachMedication")
            defaults.set(settings.actions, forKey: "coachActions")
        }
        return (incoming.count, backup.items.count - incoming.count)
    }
}
