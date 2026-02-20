//
//  ContentView.swift
//  PhotoPopupSender
//
//  Created by Bart Swart on 18/02/2026.
//

import SwiftUI
import PhotosUI

// Hoofdscherm waarmee je een foto kiest of maakt en die via HTTP naar een Windows receiver stuurt.

// MARK: - Status-model

/// Expliciete uploadstatus zodat de UI niet op tekstinhoud hoeft te vertrouwen.
private enum UploadStatus {
    case idle
    case loadingPhoto
    case readyToSend
    case uploading
    case success
    case failure(String)

    /// Leesbare melding voor de gebruiker.
    var message: String {
        switch self {
        case .idle:               return "Kies een foto om te beginnen."
        case .loadingPhoto:       return "Foto laden…"
        case .readyToSend:        return "Klaar om te versturen ✅"
        case .uploading:          return "Uploaden…"
        case .success:            return "Verstuurd ✅ (popup zou nu op je PC moeten verschijnen)"
        case .failure(let msg):   return msg
        }
    }

    var isError: Bool {
        if case .failure = self { return true }
        return false
    }

    var isSuccess: Bool {
        switch self {
        case .readyToSend, .success: return true
        default: return false
        }
    }
}

// MARK: - Gedeelde ViewModifiers

/// Geeft een zachte spring-indruk-animatie aan elk interactief element.
private struct PressEffectModifier: ViewModifier {
    @State private var isPressed = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: isPressed)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in isPressed = true }
                    .onEnded   { _ in isPressed = false }
            )
    }
}

private extension View {
    func pressEffect() -> some View { modifier(PressEffectModifier()) }
}

/// Past de omlijnd-knopstijl toe (secundaire actiekleur met rand).
private struct SecondaryButtonStyle: ViewModifier {
    var isDisabled: Bool = false

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(AppTheme.cardBackground)
            .foregroundStyle(isDisabled ? AppTheme.secondaryLabel : AppTheme.accent)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                    .strokeBorder(isDisabled ? Color(.systemFill) : AppTheme.accent, lineWidth: 1.5)
            )
    }
}

private extension View {
    func secondaryButtonAppearance(isDisabled: Bool = false) -> some View {
        modifier(SecondaryButtonStyle(isDisabled: isDisabled))
    }
}

// MARK: - Hulp-views

/// Kaart-container die een consistente achtergrond, hoekradius en schaduw toepast.
private struct CardView<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(AppTheme.itemSpacing)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
            .shadow(color: AppTheme.cardShadowColor,
                    radius: AppTheme.cardShadowRadius,
                    x: 0, y: AppTheme.cardShadowY)
    }
}

/// Primaire actieknop met een vaste, herkenbare stijl.
private struct PrimaryButton: View {
    let title: String
    let icon: String
    var isLoading: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .scaleEffect(0.85)
                } else {
                    Image(systemName: icon)
                }
                Text(title)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isDisabled ? Color(.systemFill) : AppTheme.accent)
            .foregroundStyle(isDisabled ? AppTheme.secondaryLabel : .white)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous))
        }
        .disabled(isDisabled)
        .pressEffect()
    }
}

/// Secundaire (omlijnd) actieknop.
private struct SecondaryButton: View {
    let title: String
    let icon: String
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
                    .fontWeight(.medium)
            }
            .secondaryButtonAppearance(isDisabled: isDisabled)
        }
        .disabled(isDisabled)
        .pressEffect()
    }
}

// MARK: - Hoofdview

/// SwiftUI view voor het selecteren/scannen en versturen van een foto.
struct ContentView: View {

    // MARK: - Status en invoervelden
    @State private var baseUrl: String = "http://192.168.2.20:5055" // Basis-URL van de Windows receiver (zonder pad)
    @State private var showCamera = false                           // Toont de camera-sheet

    @State private var selectedItem: PhotosPickerItem?              // Geselecteerd item uit de fotobibliotheek
    @State private var previewImage: UIImage?                       // Voorvertoning van de gekozen/gemaakte foto
    @State private var isUploading = false                          // Upload is bezig-indicator
    @State private var status: UploadStatus = .idle                 // Huidige uploadstatus

    // MARK: - UI
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.sectionSpacing) {

                    // ── App-header ──────────────────────────────────────────
                    appHeader

                    // ── Invoer voor doel-URL ────────────────────────────────
                    urlCard

                    // ── Fotoknoppen ─────────────────────────────────────────
                    photoSelectionSection

                    // ── Voorvertoning ───────────────────────────────────────
                    if let img = previewImage {
                        imagePreviewCard(img)
                    }

                    // ── Verstuurknop ────────────────────────────────────────
                    PrimaryButton(
                        title: isUploading ? "Versturen…" : "Stuur naar PC",
                        icon: "paperplane.fill",
                        isLoading: isUploading,
                        isDisabled: previewImage == nil || isUploading
                    ) {
                        Task { await send() }
                    }

                    // ── Statusmelding ───────────────────────────────────────
                    statusBanner

                    Spacer(minLength: 40)
                }
                .padding(AppTheme.pagePadding)
            }
            .background(AppTheme.pageBackground.ignoresSafeArea())
            .navigationBarHidden(true)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Gereed") {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil)
                    }
                }
            }
            // Laad een voorvertoning wanneer de gebruiker een foto kiest
            .onChange(of: selectedItem) { _, newItem in
                Task { await loadPreview(from: newItem) }
            }
            .sheet(isPresented: $showCamera) {
                ImagePicker(source: .camera) { img in
                    previewImage = img
                    status = .readyToSend
                }
            }
        }
    }

    // MARK: - Sub-views

    /// Gebrandmerkte koptekst bovenaan het scherm.
    private var appHeader: some View {
        HStack(spacing: 12) {
            Image(systemName: "photo.stack.fill")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(AppTheme.accent)

            VStack(alignment: .leading, spacing: 2) {
                Text("PhotoPopup Sender")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("Stuur foto's draadloos naar je PC")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
            }
            Spacer()
        }
        .padding(.top, 8)
    }

    /// Kaart met het URL-invoerveld.
    private var urlCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                Label("Windows receiver", systemImage: "desktopcomputer")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.secondaryLabel)

                TextField("http://192.168.2.20:5055", text: $baseUrl)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .submitLabel(.done)
                    .padding(10)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
            }
        }
    }

    /// Knoppen voor het kiezen van een foto uit de bibliotheek of de camera.
    private var photoSelectionSection: some View {
        HStack(spacing: AppTheme.itemSpacing) {
            // Bibliotheek-picker ingepakt met de gedeelde secundaire knopstijl
            PhotosPicker(selection: $selectedItem, matching: .images) {
                HStack(spacing: 8) {
                    Image(systemName: "photo.on.rectangle")
                    Text("Bibliotheek")
                        .fontWeight(.medium)
                }
                .secondaryButtonAppearance()
            }
            .pressEffect()

            SecondaryButton(
                title: "Camera",
                icon: "camera",
                isDisabled: !UIImagePickerController.isSourceTypeAvailable(.camera)
            ) {
                showCamera = true
            }
        }
    }

    /// Kaart met de voorvertoning van de gekozen foto.
    private func imagePreviewCard(_ img: UIImage) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                Label("Voorvertoning", systemImage: "photo")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.secondaryLabel)

                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 160, maxHeight: 280)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.97)))
        .animation(.easeInOut(duration: 0.25), value: previewImage != nil)
    }

    /// Statusbanner onderaan; kleur en icoon passen zich aan op basis van de uploadstatus.
    private var statusBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: status.isError ? "exclamationmark.triangle.fill"
                                             : status.isSuccess ? "checkmark.circle.fill"
                                                                 : "info.circle.fill")
                .foregroundStyle(status.isError ? .red : status.isSuccess ? .green : AppTheme.secondaryLabel)

            Text(status.message)
                .font(.footnote)
                .foregroundStyle(status.isError ? .red : status.isSuccess ? .green : AppTheme.secondaryLabel)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(
            (status.isError ? Color.red : status.isSuccess ? Color.green : Color(.systemFill))
                .opacity(0.1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
    }

    // MARK: - Helpers

    /// Laadt een UIImage-voorvertoning uit een PhotosPickerItem.
    private func loadPreview(from item: PhotosPickerItem?) async {
        guard let item else { return }
        status = .loadingPhoto
        do {
            if let data = try await item.loadTransferable(type: Data.self),
               let ui = UIImage(data: data) {
                previewImage = ui
                status = .readyToSend
            } else {
                status = .failure("Kon foto niet laden.")
            }
        } catch {
            status = .failure("Fout bij laden: \(error.localizedDescription)")
        }
    }

    /// Converteert de afbeelding naar JPEG en verstuurt die naar de server.
    private func send() async {
        guard let previewImage else { return }
        isUploading = true
        defer { isUploading = false }

        guard let jpegData = previewImage.jpegData(compressionQuality: 0.92) else {
            status = .failure("Kon JPEG niet maken.")
            return
        }

        // Bouw endpoint-URL (zorg dat trailing slashes verwijderd zijn)
        let trimmed = baseUrl
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(trimmed)/push-photo") else {
            status = .failure("URL is ongeldig.")
            return
        }

        status = .uploading
        do {
            try await uploadJPEG(to: url, jpegData: jpegData)
            status = .success
        } catch {
            status = .failure("Upload mislukt: \(error.localizedDescription)")
        }
    }

    /// Maakt een multipart/form-data POST met het JPEG-bestand.
    private func uploadJPEG(to url: URL, jpegData: Data) async throws {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"photo.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(jpegData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        let (data, resp) = try await URLSession.shared.upload(for: request, from: body)
        guard let http = resp as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200...299).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw NSError(domain: "Upload", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: msg])
        }
    }
}

