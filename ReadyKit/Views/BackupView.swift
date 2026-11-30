import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ReadyKitBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw BackupError.invalidContents }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct BackupView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("appLanguage") private var language = "el"
    @AppStorage("lastBackupExport") private var lastExport = 0.0
    @State private var includeSettings = false
    @State private var restoreSettings = false
    @State private var document = ReadyKitBackupDocument()
    @State private var exporting = false
    @State private var importing = false
    @State private var pending: InventoryBackup?
    @State private var existingIDs = Set<UUID>()
    @State private var message: String?
    @State private var busy = false
    private var greek: Bool { language == "el" }
    private func t(_ el: String, _ en: String) -> String { greek ? el : en }

    var body: some View {
        Form {
            Section(t("Προστασία αποθέματος", "Protect your inventory")) {
                Text(t("Το απόθεμα βρίσκεται σε αυτή τη συσκευή. Για μεταφορά σε νέο iPhone, εξήγαγε backup στα Αρχεία, π.χ. στο iCloud Drive. Δεν υπάρχει ακόμη αυτόματος συγχρονισμός ReadyKit.", "Inventory lives on this device. To move to another iPhone, export a backup to Files, such as iCloud Drive. Automatic ReadyKit sync is not available yet."))
                if lastExport > 0 {
                    LabeledContent(t("Τελευταία εξαγωγή", "Last export"), value: Date(timeIntervalSince1970: lastExport).formatted(date: .abbreviated, time: .shortened))
                    Text(t("Η ημερομηνία επιβεβαιώνει την εξαγωγή, όχι ότι το αρχείο παραμένει διαθέσιμο ή ανέβηκε στο iCloud.", "This records export completion, not whether the file is still available or uploaded to iCloud.")).font(.caption).foregroundStyle(.secondary)
                } else { Label(t("Δεν έχει εξαχθεί backup", "No backup exported"), systemImage: "exclamationmark.triangle").foregroundStyle(.orange) }
            }
            Section(t("Εξαγωγή", "Export")) {
                Toggle(t("Συμπερίληψη οικογενειακού προφίλ και ρυθμίσεων", "Include household profile and settings"), isOn: $includeSettings)
                Text(t("Περιλαμβάνει όλα τα προϊόντα, τις σημειώσεις και τις φωτογραφίες. Το αρχείο δεν έχει κωδικό και μπορεί να περιέχει προσωπικά ή ιατρικά στοιχεία. Αποθήκευσέ το σε ιδιωτικό χώρο.", "Includes all items, notes and photos. The file is not password-protected and may contain personal or medical details. Save it somewhere private.")).font(.caption)
                Button(t("Εξαγωγή στα Αρχεία", "Export to Files")) { exportBackup() }.disabled(busy)
            }
            Section(t("Εισαγωγή", "Import")) {
                Button(t("Επιλογή backup", "Choose backup")) { importing = true }.disabled(busy)
                Text(t("Προστίθενται μόνο εγγραφές με νέο αναγνωριστικό. Οι υπάρχουσες δεν αλλάζουν και οι ποσότητες δεν αθροίζονται. Η επανεισαγωγή του ίδιου αρχείου δεν δημιουργεί διπλότυπα.", "Only entries with new IDs are added. Existing entries are unchanged and quantities are not summed. Reimporting the same file does not create duplicates.")).font(.caption)
            }
            if let backup = pending {
                Section(t("Προεπισκόπηση εισαγωγής", "Import preview")) {
                    LabeledContent(t("Δημιουργήθηκε", "Created"), value: backup.createdAt.formatted(date: .abbreviated, time: .shortened))
                    LabeledContent(t("Νέα προϊόντα", "New items"), value: "\(backup.newItems(existingIDs: existingIDs).count)")
                    LabeledContent(t("Υπάρχουν ήδη — παράλειψη", "Already present — skip"), value: "\(backup.items.count - backup.newItems(existingIDs: existingIDs).count)")
                    if backup.settings != nil {
                        Toggle(t("Αντικατάσταση προφίλ και ρυθμίσεων από το backup", "Replace profile and settings from backup"), isOn: $restoreSettings)
                    }
                    Button(t("Εισαγωγή νέων εγγραφών", "Import new entries")) { importBackup(backup) }.disabled(busy)
                    Button(t("Ακύρωση", "Cancel"), role: .cancel) { pending = nil }
                }
            }
            if busy { ProgressView() }
        }
        .navigationTitle(t("Backup & μεταφορά", "Backup & transfer"))
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "ReadyKit-\(Date.now.formatted(.iso8601.year().month().day()))") { result in
            if case .success = result { lastExport = Date.now.timeIntervalSince1970 }
            if case .failure(let error) = result { show(error) }
            document = ReadyKitBackupDocument() // Release the potentially large photo payload.
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                // Bounded read avoids trusting a large file's claimed metadata size.
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                let data = try handle.read(upToCount: InventoryBackup.maximumBytes + 1) ?? Data()
                let backup = try InventoryBackup.decode(data)
                let items = try context.fetch(FetchDescriptor<EmergencyItem>())
                existingIDs = Set(items.map(\.id))
                restoreSettings = false
                pending = backup
            } catch { pending = nil; show(error) }
        }
        .alert(t("Backup", "Backup"), isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) { message = nil }
        } message: { Text(message ?? "") }
    }
    private func exportBackup() {
        busy = true
        defer { busy = false }
        do {
            document = ReadyKitBackupDocument(data: try InventoryBackupStore.snapshot(context: context, includeSettings: includeSettings).encoded())
            exporting = true
        } catch { show(error) }
    }
    private func importBackup(_ backup: InventoryBackup) {
        busy = true
        defer { busy = false }
        do {
            try context.save()
            let result = try InventoryBackupStore.restore(backup, container: context.container, restoreSettings: restoreSettings)
            pending = nil
            Task {
                do { _ = try await NotificationManager.shared.refresh(context: ModelContext(context.container)) }
                catch { UserDefaults.standard.set(true, forKey: "notificationSchedulingFailed") }
            }
            message = t("Προστέθηκαν \(result.added) εγγραφές. Παραλείφθηκαν \(result.skipped) υπάρχουσες. Κλείσε και άνοιξε την εφαρμογή αν δεν εμφανίζονται άμεσα.", "Added \(result.added) entries. Skipped \(result.skipped) existing entries. Reopen the app if they do not appear immediately.")
        } catch { show(error) }
    }
    private func show(_ error: Error) {
        message = (error as? BackupError)?.message(greek: greek) ?? t("Η διαδικασία απέτυχε. Δοκίμασε ξανά και έλεγξε τον διαθέσιμο χώρο. ", "Operation failed. Retry and check available storage. ") + error.localizedDescription
    }
}
