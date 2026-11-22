import Foundation
import Testing
@testable import VignetteCore

/// Sofia city center, used as the circle center in most tests.
private let sofia = (latitude: 42.6977, longitude: 23.3219)

private func sofiaCircle(radiusKm: Double) -> CityCircle {
    CityCircle(latitude: sofia.latitude, longitude: sofia.longitude, radius: radiusKm * 1000, centerAccuracy: 10)
}

@Test func samePointIsZeroMeters() {
    #expect(distance(fromLatitude: 42.7, longitude: 23.3, toLatitude: 42.7, longitude: 23.3) == 0)
}

@Test func oneDegreeOfLatitudeIsAbout111Km() {
    // On a sphere of 6371 km: 2π × 6371 / 360 = 111.195 km.
    let meters = distance(fromLatitude: 0, longitude: 0, toLatitude: 1, longitude: 0)
    #expect(abs(meters - 111_195) < 1)
}

@Test func oneDegreeOfLongitudeShrinksNorthwards() {
    // At 60° north the meridians are half as far apart as at the equator.
    let meters = distance(fromLatitude: 60, longitude: 0, toLatitude: 60, longitude: 1)
    #expect(abs(meters - 55_597) < 1)
}

@Test func distanceIsTheSameBothWays() {
    let there = distance(fromLatitude: 42.6977, longitude: 23.3219, toLatitude: 42.1354, longitude: 24.7453)
    let back = distance(fromLatitude: 42.1354, longitude: 24.7453, toLatitude: 42.6977, longitude: 23.3219)
    #expect(abs(there - back) < 0.001)
}

@Test(arguments: [
    // (to latitude, to longitude, expected km): straight-line distances from Sofia.
    (42.1354, 24.7453, 132.5),  // Plovdiv
    (43.2141, 27.9147, 378.1),  // Varna
])
func realDistancesFromSofia(lat: Double, lon: Double, expectedKm: Double) {
    let km = distance(fromLatitude: sofia.latitude, longitude: sofia.longitude, toLatitude: lat, longitude: lon) / 1000
    #expect(abs(km - expectedKm) < 0.1)
}

@Test func crossingTheDateLineTakesTheShortWay() {
    // 179.9° E to 179.9° W is 0.2° apart, not 359.8°.
    let meters = distance(fromLatitude: 0, longitude: 179.9, toLatitude: 0, longitude: -179.9)
    #expect(abs(meters - 22_239) < 1)
}

@Test func centerIsInside() {
    #expect(sofiaCircle(radiusKm: 10).contains(latitude: sofia.latitude, longitude: sofia.longitude))
}

@Test func pointsNearTheEdge() {
    let circle = sofiaCircle(radiusKm: 10)
    // 0.089° of latitude ≈ 9.9 km, 0.091° ≈ 10.1 km (1° ≈ 111.2 km).
    #expect(circle.contains(latitude: sofia.latitude + 0.089, longitude: sofia.longitude))
    #expect(!circle.contains(latitude: sofia.latitude + 0.091, longitude: sofia.longitude))
}

@Test func theEdgeItselfCountsAsInside() {
    let point = (latitude: 42.75, longitude: 23.40)
    var circle = sofiaCircle(radiusKm: 1)
    circle.radius = circle.distance(toLatitude: point.latitude, longitude: point.longitude)
    #expect(circle.contains(latitude: point.latitude, longitude: point.longitude))
}

@Test func plovdivIsOutsideA30KmSofiaCircle() {
    #expect(!sofiaCircle(radiusKm: 30).contains(latitude: 42.1354, longitude: 24.7453))
}

@Test func circleSurvivesAJSONRoundTrip() throws {
    let circle = sofiaCircle(radiusKm: 10)
    let data = try JSONEncoder().encode(circle)
    #expect(try JSONDecoder().decode(CityCircle.self, from: data) == circle)
}

@Test func coordinatesAlwaysUseDots() {
    #expect(formatCoordinates(latitude: 42.697712, longitude: 23.321901) == "42.69771, 23.32190")
}
