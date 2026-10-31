import Foundation
import Testing
@testable import VignetteCore

@Test func vignetteTimeZoneIsSofia() {
    #expect(vignetteTimeZone.identifier == "Europe/Sofia")
}
