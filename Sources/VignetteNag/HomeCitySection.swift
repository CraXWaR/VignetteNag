import CoreLocation
import SwiftUI
import VignetteCore

/// Location access, "Where am I?", the saved city circle and its radius.
struct HomeCitySection: View {
    private let store = CityStore.shared
    private let location = LocationService.shared
    private let monitor = CityMonitor.shared

    /// The slider's value in km. Saved when the slider is released.
    @State private var radiusKm = (CityStore.shared.city?.radius ?? 10_000) / 1000
    /// True from the "use my location" tap until the fix arrives or fails.
    @State private var isSettingCenter = false

    var body: some View {
        Section {
            LocationAccessRow()
            WhereAmIRows()

            LabeledContent("Background watch") {
                watchStatus
            }

            if let city = store.city {
                LabeledContent("Center", value: centerText(city))
                if let fix = location.lastFix {
                    LabeledContent("Last position", value: positionText(city: city, fix: fix))
                }
            }

            Button(store.city == nil ? "Use my location as city center" : "Move center to my location",
                   systemImage: "mappin.and.ellipse") {
                isSettingCenter = true
                location.requestLocation()
            }
            .disabled(!location.isAllowed || location.isLocating)

            VStack(alignment: .leading) {
                Text("Radius: \(String(format: "%.1f", radiusKm)) km")
                // 0.3 km is the smallest, for the walk test in P7.3.
                Slider(value: $radiusKm, in: 0.3...30, step: 0.1, onEditingChanged: { isEditing in
                    if !isEditing { saveRadius() }
                })
            }
        } header: {
            Text("Home city")
        } footer: {
            Text("Set the center at home. iOS watches the circle in the background; Last position uses the last Where am I? fix.")
        }
        // A fix we asked for as the new center has arrived (or failed).
        .onChange(of: location.isLocating) {
            guard isSettingCenter, !location.isLocating else { return }
            isSettingCenter = false
            if location.fixError == nil, let fix = location.lastFix {
                saveCenter(fix)
            }
        }
    }

    private func saveCenter(_ fix: LocationFix) {
        store.save(CityCircle(latitude: fix.latitude, longitude: fix.longitude,
                              radius: radiusKm * 1000, centerAccuracy: fix.accuracy))
    }

    /// Without a center yet, the radius is simply used when one is set.
    private func saveRadius() {
        guard var city = store.city, city.radius != radiusKm * 1000 else { return }
        city.radius = radiusKm * 1000
        store.save(city)
    }

    /// "Inside for 2 hr, 5 min (app open only)".
    private var watchStatus: Text {
        let note = switch location.status {
        case .authorizedAlways: ""
        case .authorizedWhenInUse: " (app open only)"
        default: " (location off)"
        }
        switch monitor.state {
        case .noCity:
            return Text("Off, no city set")
        case .watching:
            return Text("Watching\(note)")
        case .inside(let since):
            return Text("Inside for \(Text(since, style: .relative))\(note)")
        case .outside(let since):
            return Text("Outside for \(Text(since, style: .relative))\(note)")
        }
    }

    private func centerText(_ city: CityCircle) -> String {
        "\(formatCoordinates(latitude: city.latitude, longitude: city.longitude)) ± \(Int(city.centerAccuracy)) m"
    }

    /// "Inside, 2.3 km from center".
    private func positionText(city: CityCircle, fix: LocationFix) -> String {
        let km = city.distance(toLatitude: fix.latitude, longitude: fix.longitude) / 1000
        let place = city.contains(latitude: fix.latitude, longitude: fix.longitude) ? "Inside" : "Outside"
        return "\(place), \(String(format: "%.1f", km)) km from center"
    }
}
