import SwiftUI
import VignetteCore

/// The big "am I OK to drive?" card at the top of the Vignette tab.
struct StatusCard: View {
    /// nil when no vignette has been saved.
    let vignette: Vignette?
    /// Passed in so the parent decides when the card refreshes.
    let now: Date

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

    private var status: VignetteStatus? {
        vignette?.status(at: now)
    }

    /// Only a vignette that is valid right now is green. "Not started" is red too.
    private var isValid: Bool {
        if case .valid = status { return true }
        return false
    }

    private var color: Color {
        isValid ? .green : .red
    }

    private var iconName: String {
        isValid ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
    }

    private var title: String {
        guard let status else { return "No vignette" }
        switch status {
        case .notStarted: return "Not started yet"
        case .valid(daysLeft: 0): return "Valid, expires today"
        case .valid(daysLeft: 1): return "Valid, 1 day left"
        case .valid(let daysLeft): return "Valid, \(daysLeft) days left"
        case .expired: return "Expired"
        }
    }

    private var subtitle: String {
        guard let vignette, let status else { return "Add one below" }
        switch status {
        case .notStarted: return "\(vignette.plate), starts \(vignette.start.sofiaText)"
        case .valid: return "\(vignette.plate), until \(vignette.expiry.sofiaText)"
        case .expired: return "\(vignette.plate), expired \(vignette.expiry.sofiaText)"
        }
    }
}
