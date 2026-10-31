import SwiftUI

/// The looks the card can have. Only used to preview them until P1.3 gets the real
/// status from the saved vignette.
enum PreviewStatus: String, CaseIterable, Identifiable {
    case valid = "Valid"
    case expired = "Expired"
    case none = "None"

    var id: Self { self }
}

/// The big "am I OK to drive?" card at the top of the Vignette tab.
struct StatusCard: View {
    let status: PreviewStatus

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: iconName)
                .font(.largeTitle)
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title3.bold())
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
        .listRowBackground(color.opacity(0.15))
    }

    private var color: Color {
        status == .valid ? .green : .red
    }

    private var iconName: String {
        status == .valid ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
    }

    private var title: String {
        switch status {
        case .valid: "Valid, 12 days left"
        case .expired: "Expired"
        case .none: "No vignette"
        }
    }

    private var subtitle: String {
        switch status {
        case .valid: "CA1234AB, annual"
        case .expired: "CA1234AB, expired 3 days ago"
        case .none: "Add one below"
        }
    }
}
