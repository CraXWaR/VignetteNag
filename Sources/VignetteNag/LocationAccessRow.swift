import CoreLocation
import SwiftUI
import UIKit

/// A tappable banner: the location state, what it means for the alarm, and the fix.
struct LocationAccessRow: View {
    private let location = LocationService.shared
    @Environment(\.openURL) private var openURL

    var body: some View {
        let banner = currentBanner
        Group {
            if let action = banner.action {
                Button {
                    perform(action)
                } label: {
                    BannerContent(banner: banner, showsChevron: true)
                }
            } else {
                BannerContent(banner: banner, showsChevron: false)
            }
        }
        .listRowBackground(banner.color.opacity(0.15))
    }

    /// One case per state; the first match wins.
    private var currentBanner: Banner {
        switch location.status {
        case .notDetermined:
            Banner(icon: "location.circle.fill", color: .blue,
                   title: "Location: \(location.status.title)",
                   message: "The alarm needs your location. Tap to allow it.",
                   action: .askPermission)
        case .denied:
            Banner(icon: "xmark.circle.fill", color: .red,
                   title: "Location: \(location.status.title)",
                   message: "The alarm can't work. Tap, then set Location to Always.",
                   action: .openSettings)
        case .restricted:
            Banner(icon: "xmark.circle.fill", color: .red,
                   title: "Location: \(location.status.title)",
                   message: "Blocked by Screen Time or a device profile, so the alarm can't work.",
                   action: nil)
        case .authorizedWhenInUse:
            Banner(icon: "exclamationmark.triangle.fill", color: .orange,
                   title: "Location: \(location.status.title)",
                   message: "The alarm only works while the app is open. Tap, then set Location to Always.",
                   action: .openSettings)
        case .authorizedAlways where !location.isPrecise:
            Banner(icon: "exclamationmark.triangle.fill", color: .orange,
                   title: "Location: Always, Precise off",
                   message: "Leaving the city can't be detected reliably. Tap, then turn on Precise Location.",
                   action: .openSettings)
        case .authorizedAlways:
            Banner(icon: "checkmark.circle.fill", color: .green,
                   title: "Location: \(location.status.title)",
                   message: "The alarm works even when the app is closed.",
                   action: nil)
        @unknown default:
            Banner(icon: "questionmark.circle.fill", color: .gray,
                   title: "Location: \(location.status.title)",
                   message: "Tap to check it in Settings.",
                   action: .openSettings)
        }
    }

    private func perform(_ action: BannerAction) {
        switch action {
        case .askPermission:
            location.requestWhenInUse()
        case .openSettings:
            openURL(URL(string: UIApplication.openSettingsURLString)!)
        }
    }
}

/// What the banner shows for one location state.
private struct Banner {
    let icon: String
    let color: Color
    let title: String
    let message: String
    /// nil = nothing to fix, so the row isn't tappable.
    let action: BannerAction?
}

private enum BannerAction {
    case askPermission
    case openSettings
}

/// The banner's look: icon, title, message and an optional chevron.
private struct BannerContent: View {
    let banner: Banner
    let showsChevron: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: banner.icon)
                .font(.title2)
                .foregroundStyle(banner.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(banner.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(banner.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if showsChevron {
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
        }
    }
}
