import SwiftUI
/// UI preview with sample data: the buttons do nothing yet.

struct VignetteTab: View {
    // @State is the view's own short-lived memory: enough to make the controls
    // respond, but it's gone when the app closes.
    @State private var previewStatus = PreviewStatus.valid
    @State private var plate = "CA1234AB"
    @State private var type = "Annual"
    @State private var start = Date.now
    @State private var expiry = Date.now.addingTimeInterval(12 * 24 * 3600)
    @State private var radiusKm = 10.0

    private let types = ["Weekend", "Weekly", "Monthly", "Quarterly", "Annual"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    StatusCard(status: previewStatus)
                    Picker("Preview", selection: $previewStatus) {
                        ForEach(PreviewStatus.allCases) { status in
                            Text(status.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text("Preview with sample data. Nothing is saved or monitored yet.")
                }

                Section("Vignette") {
                    TextField("Plate", text: $plate)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    Picker("Type", selection: $type) {
                        ForEach(types, id: \.self) { Text($0) }
                    }
                    DatePicker("Start", selection: $start)
                    DatePicker("Expiry", selection: $expiry)
                    Button("Save") {}
                }

                Section("Home city") {
                    LabeledContent("Position", value: "Inside")
                    Button("Use my current location as city center", systemImage: "location") {}
                    VStack(alignment: .leading) {
                        Text("Radius: \(radiusKm, format: .number) km")
                        Slider(value: $radiusKm, in: 1...30, step: 1)
                    }
                }
            }
            .navigationTitle("Vignette")
        }
    }
}
