import SwiftUI
import VignetteCore

/// The form for adding or editing the vignette.
struct VignetteEditor: View {
    private let store = VignetteStore.shared
    @Environment(\.dismiss) private var dismiss

    // The draft. Each time the sheet opens it starts again from what's saved.
    @State private var plate: String
    @State private var type: VignetteType
    @State private var start: Date
    @State private var expiry: Date

    init() {
        // Start from the saved vignette, or from a fresh suggestion.
        let saved = VignetteStore.shared.vignette
        let initialType = saved?.type ?? .annual
        let initialStart = saved?.start ?? .now
        _plate = State(initialValue: saved?.plate ?? "")
        _type = State(initialValue: initialType)
        _start = State(initialValue: initialStart)
        _expiry = State(initialValue: saved?.expiry ?? suggestedExpiry(type: initialType, start: initialStart))
    }

    private var draft: Vignette {
        Vignette(
            plate: plate.trimmingCharacters(in: .whitespaces),
            type: type,
            start: start,
            expiry: expiry
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Plate, e.g. CA1234AB", text: $plate)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    Picker("Type", selection: $type) {
                        ForEach(VignetteType.allCases, id: \.self) { type in
                            Text(type.title)
                        }
                    }
                    DatePicker("Start", selection: $start)
                    DatePicker("Expiry", selection: $expiry)
                } footer: {
                    Text("Expiry is suggested from the type and start. Check it against your BG TOLL confirmation. All times are Sofia time.")
                }
            }
            // Makes the date pickers show and pick Sofia time.
            .environment(\.timeZone, vignetteTimeZone)
            .navigationTitle(store.vignette == nil ? "Add vignette" : "Edit vignette")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.save(draft)
                        dismiss()
                    }
                    .disabled(draft.plate.isEmpty)
                }
            }
        }
        .onChange(of: plate) { plate = plate.uppercased() }
        // Changing the type or start fills in a new suggested expiry.
        .onChange(of: type) { suggestExpiry() }
        .onChange(of: start) { suggestExpiry() }
    }

    private func suggestExpiry() {
        expiry = suggestedExpiry(type: type, start: start)
    }
}
