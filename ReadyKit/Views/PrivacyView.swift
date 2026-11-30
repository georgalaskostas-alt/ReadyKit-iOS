import SwiftUI

struct PrivacyView: View {
    @AppStorage("appLanguage") private var language = "el"
    @AppStorage("onlineProductLookup") private var onlineLookup = false
    private func t(_ el: String, _ en: String) -> String { language == "el" ? el : en }
    var body: some View {
        Form {
            Section(t("Στη συσκευή σου", "On your device")) {
                Text(t("Το απόθεμα, οι φωτογραφίες, το οικογενειακό προφίλ και η λίστα ενεργειών αποθηκεύονται τοπικά. Δεν υπάρχει λογαριασμός ReadyKit, διαφήμιση ή υπηρεσία analytics στον τρέχοντα κώδικα.", "Inventory, photos, household profile and action list are stored locally. The current app has no ReadyKit account, advertising or analytics service."))
                Text(t("Η εξαγωγή backup δημιουργεί αρχείο που διαχειρίζεσαι εσύ. Αν το αποθηκεύσεις στο iCloud Drive, ισχύουν οι ρυθμίσεις και οι όροι του λογαριασμού σου. Δεν είναι αυτόματος συγχρονισμός.", "Export creates a file you control. If saved to iCloud Drive, your account settings and terms apply. This is not automatic sync."))
            }
            Section(t("Online αναζήτηση", "Online lookup")) {
                Toggle(t("Αναζήτηση στο Open Food Facts", "Search Open Food Facts"), isOn: $onlineLookup)
                Text(t("Στέλνεται ο κωδικός barcode στο Open Food Facts. Η υπηρεσία και ο πάροχος εικόνων λαμβάνουν επίσης τα στοιχεία σύνδεσης, όπως τη διεύθυνση IP. Το οικογενειακό προφίλ και οι δικές σου φωτογραφίες δεν αποστέλλονται. Μπορείς πάντα να καταχωρείς χειροκίνητα.", "The barcode is sent to Open Food Facts. That service and the image provider also receive connection details such as your IP address. Your household profile and your own photos are not sent. Manual entry is always available."))
                Link("Open Food Facts — Privacy", destination: URL(string: "https://world.openfoodfacts.org/privacy")!)
                Link("Open Food Facts — Data & image licenses", destination: URL(string: "https://world.openfoodfacts.org/terms-of-use")!)
                Text(t("Τα στοιχεία προέρχονται από συνεισφορές χρηστών και μπορεί να είναι ελλιπή. Επιβεβαίωσε ποσότητες, αλλεργιογόνα και λήξη από τη συσκευασία.", "Product data is contributed by users and may be incomplete. Verify quantities, allergens and expiry against the package."))
            }
            Section(t("Έλεγχος δεδομένων", "Data control")) {
                Text(t("Διαγράφεις μεμονωμένα προϊόντα από το Απόθεμα. Το οικογενειακό προφίλ τροποποιείται από τις Ρυθμίσεις. Η διαγραφή της εφαρμογής αφαιρεί τα τοπικά δεδομένα της, αλλά όχι αρχεία backup που έχεις εξαγάγει. Αυτά διαγράφονται από τα Αρχεία και τυχόν αντίγραφα από τον πάροχο όπου τα αποθήκευσες.", "Delete individual items from Inventory and edit your household profile in Settings. Deleting the app removes its local data, but not exported backup files. Delete those using Files and manage any retained copies with the storage provider."))
            }
            Section(t("Σύμβουλος προετοιμασίας", "Preparedness coach")) {
                Text(t("Οι προτάσεις υπολογίζονται στη συσκευή. Δεν υπάρχει ακόμη συνομιλία AI ή ζωντανή ενημέρωση κινδύνων. Οι παραπομπές ανοίγουν εξωτερικούς ιστοτόπους με τη δική τους πολιτική ιδιωτικότητας.", "Suggestions are calculated on the device. AI chat and live hazard alerts are not connected yet. Source links open external websites with their own privacy policies."))
            }
        }.navigationTitle(t("Ιδιωτικότητα & πηγές", "Privacy & sources"))
    }
}
