import Combine
import SwiftUI
import VignetteCore

/// The main screen: the status card, the saved vignette (read-only, edited in a
/// sheet) and the home city.
struct VignetteTab: View {
    private let store = VignetteStore.shared
    private let exitHandler = ExitHandler.shared
    @Environment(\.scenePhase) private var scenePhase

    /// True while the edit sheet is open.
    @State private var isEditing = false

    /// "Now" for the status card. Refreshed every minute and whenever the app comes
    /// back to the screen.
    @State private var now = Date.now
    private let minuteTimer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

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
                        if case .valid = vignette.status(at: now) {
                            Toggle("Notify when I leave with a valid vignette", isOn: Binding(
                                get: { exitHandler.notifiesValidExits },
                                set: { exitHandler.setNotifiesValidExits($0) }
                            ))
                        }
                    }
                    Button(store.vignette == nil ? "Add vignette" : "Edit") {
                        isEditing = true
                    }
                } header: {
                    Text("Vignette")
                } footer: {
                    Text("Turning the notification off lasts until this vignette expires.")
                }

                HomeCitySection()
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
