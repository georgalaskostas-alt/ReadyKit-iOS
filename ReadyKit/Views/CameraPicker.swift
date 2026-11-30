import SwiftUI
import UIKit
import AVFoundation

private struct CameraCaptureController: UIViewControllerRepresentable {
    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraCaptureController
        init(parent: CameraCaptureController) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onImage(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}

struct CameraPicker: View {
    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var allowed = false
    @State private var checked = false
    var body: some View {
        Group {
            if allowed { CameraCaptureController(onImage: onImage) }
            else if checked {
                VStack(spacing: 20) {
                    ContentUnavailableView(L10n.text("Η κάμερα δεν είναι διαθέσιμη", "Camera unavailable"), systemImage: "camera",
                        description: Text(L10n.text("Επίτρεψε την κάμερα στις Ρυθμίσεις ή χρησιμοποίησε τις Φωτογραφίες και χειροκίνητη καταχώρηση.", "Allow camera access in Settings, or use Photos and manual entry.")))
                    Button(L10n.text("Ρυθμίσεις", "Settings")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    Button(L10n.text("Κλείσιμο", "Close")) { dismiss() }
                }
            } else { ProgressView() }
        }.task {
            guard UIImagePickerController.isSourceTypeAvailable(.camera) else { checked = true; return }
            let status = AVCaptureDevice.authorizationStatus(for: .video)
            if status == .notDetermined { allowed = await AVCaptureDevice.requestAccess(for: .video) }
            else { allowed = status == .authorized }
            checked = true
        }
    }
}
