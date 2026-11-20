import Combine
import SwiftUI
import VignetteCore

/// The main screen: the status card, the saved vignette (read-only, edited in a
/// sheet) and the home city (still sample data until P6.2).
struct VignetteTab: View {
    private let store = VignetteStore.shared
    @Environment(\.scenePhase) private var scenePhase

    /// True while the edit sheet is open.
    @State private var isEditing = false

    /// "Now" for the status card. Refreshed every minute and whenever the app comes
    /// back to the screen.
    @State private var now = Date.now
    private let minuteTimer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    @State private var radiusKm = 10.0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    StatusCard(vignette: store.vignette, now: now)
                }

                Section {
                    if let vignette = store.vignette {
                        LabeledContent("Plate", value: vignette.plate)
                        LabeledContent("Type", value: vignette.type.title)
                        LabeledContent("Start", value: vignette.start.sofiaText)
                        LabeledContent("Expiry", value: vignette.expiry.sofiaText)
                    }
                    Button(store.vignette == nil ? "Add vignette" : "Edit") {
                        isEditing = true
                    }
                } header: {
                    Text("Vignette")
                }

                Section {
                    LocationAccessRow()
                    WhereAmIRows()
                    Button("Use my current location as city center", systemImage: "location") {}
                    VStack(alignment: .leading) {
                        Text("Radius: \(radiusKm, format: .number) km")
                        Slider(value: $radiusKm, in: 1...30, step: 1)
                    }
                } header: {
                    Text("Home city")
                } footer: {
                    Text("The center button and radius are still sample data.")
                }
            }
            .navigationTitle("Vignette")
            .sheet(isPresented: $isEditing) {
                VignetteEditor()
            }
        }
        .onReceive(minuteTimer) { now = $0 }
        .onChange(of: scenePhase) {
            if scenePhase == .active { now = .now }
        }
        .onChange(of: store.vignette) { now = .now }
    }
}
