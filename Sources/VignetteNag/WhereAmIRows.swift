import SwiftUI

/// "Where am I?": one position fix with its coordinates, accuracy and age.
struct WhereAmIRows: View {
    private let location = LocationService.shared

    var body: some View {
        Button("Where am I?", systemImage: "location.magnifyingglass") {
            location.requestLocation()
        }
        .disabled(!location.isAllowed || location.isLocating)

        if location.isLocating {
            HStack {
                ProgressView()
                Text("Locating…")
                    .foregroundStyle(.secondary)
            }
        } else if let fixError = location.fixError {
            Text(fixError)
                .foregroundStyle(.red)
        } else if let fix = location.lastFix {
            LabeledContent("Coordinates", value: fix.coordinatesText)
            LabeledContent("Accuracy", value: "± \(Int(fix.accuracy)) m")
            LabeledContent("Taken") {
                Text("\(Text(fix.date, style: .relative)) ago")
            }
        }
    }
}
