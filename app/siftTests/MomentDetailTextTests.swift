import CoreLocation
import Foundation
import Testing

@testable import sift

struct MomentDetailTextTests {
  private func display(_ localeID: String) -> DisplayCalendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    calendar.locale = Locale(identifier: localeID)
    return DisplayCalendar(calendar: calendar)
  }

  /// Nov 5 2026, 8:30 PM in Boston.
  private let start = Date(timeIntervalSince1970: 1_793_928_600)
  private let tdGarden = CLLocation(latitude: 42.3662, longitude: -71.0621)

  private func moment(minutes: [Double], at location: CLLocation?) throws -> Moment {
    let photos = minutes.enumerated().map { index, minute in
      PhotoMeta(id: "p\(index)", date: start.addingTimeInterval(minute * 60), location: location)
    }
    return try #require(Moment(photos: photos))
  }

  /// Foundation puts a narrow no-break space before "PM".
  private func plain(_ text: String) -> String {
    text.replacingOccurrences(of: "\u{202F}", with: " ")
  }

  // MARK: Formatting

  @Test func timeUsesTheRegionsClock() {
    #expect(plain(display("en_US").time(of: start)) == "8:30 PM")
    #expect(display("de_DE").time(of: start) == "20:30")
  }

  @Test func durationIsHoursAndMinutes() {
    #expect(display("en_US").duration(2 * 3600 + 52 * 60 + 20) == "2 hr, 52 min")
    #expect(display("en_US").duration(45 * 60) == "45 min")
  }

  @Test func distanceUsesTheRegionsUnits() {
    #expect(display("en_US").distance(meters: 150) == "500 ft")
    #expect(display("de_DE").distance(meters: 150) == "150 m")
  }

  // MARK: Why these are together

  @Test func locatedMomentGivesItsLengthAndSize() throws {
    let moment = try moment(minutes: [0, 60, 172], at: tdGarden)
    #expect(moment.whyTogether(in: display("de_DE")) == "Taken over 2 Std., 52 Min., all within 10 m of each other.")
  }

  @Test func spreadOutMomentRoundsUpTheDistance() throws {
    // About 133 m apart, so any two photos are within 140 m.
    let photos = [
      PhotoMeta(id: "a", date: start, location: tdGarden),
      PhotoMeta(
        id: "b", date: start.addingTimeInterval(600), location: CLLocation(latitude: 42.3674, longitude: -71.0621)),
    ]
    let moment = try #require(Moment(photos: photos))
    #expect(moment.whyTogether(in: display("de_DE")).hasSuffix("all within 140 m of each other."))
  }

  @Test func momentWithoutLocationsGivesTheGapRule() throws {
    let moment = try moment(minutes: [0, 30, 45], at: nil)
    #expect(moment.whyTogether(in: display("en_US")) == "Taken over 45 min, with no gap longer than 1 hr, 30 min.")
  }

  @Test func quickMomentSaysWithinAMinute() throws {
    let moment = try moment(minutes: [0, 0.5], at: nil)
    #expect(moment.whyTogether(in: display("en_US")).hasPrefix("Taken within a minute,"))
  }

  @Test func singlePhotoSaysNothingElseWasNearby() throws {
    let moment = try moment(minutes: [0], at: tdGarden)
    #expect(moment.whyTogether(in: display("en_US")) == "A single photo, with nothing else taken within 1 hr, 30 min.")
  }

  // MARK: Piles

  private func stack(size: Int) throws -> Stack {
    let photos = (0..<size).map { PhotoMeta(id: "s\($0)", date: start.addingTimeInterval(Double($0)), location: nil) }
    return try #require(Stack(photos: photos))
  }

  @Test func coverIsTheMiddleShot() throws {
    #expect(try stack(size: 5).coverPhoto.id == "s2")
    #expect(try stack(size: 1).coverPhoto.id == "s0")
  }

  @Test func pileHasTheCoverOnTopAndTheOldestJustUnderIt() throws {
    #expect(try stack(size: 5).pilePhotos.map(\.id) == ["s4", "s3", "s1", "s0", "s2"])
    #expect(try stack(size: 2).pilePhotos.map(\.id) == ["s0", "s1"])
    #expect(try stack(size: 1).pilePhotos.map(\.id) == ["s0"])
  }

  @Test func bestGuessIsOnTopOfThePile() throws {
    var stack = try stack(size: 4)
    stack.bestGuess = BestGuess(photo: stack.photosOldestFirst[3], reasons: [.sharpest])
    #expect(stack.pilePhotos.map(\.id) == ["s2", "s1", "s0", "s3"])
  }

  @Test func onlyStacksOfSeveralMarkTheBestGuess() throws {
    var several = try stack(size: 3)
    several.bestGuess = BestGuess(photo: several.photosOldestFirst[1], reasons: [.sharpest])
    #expect(several.isBestGuess(several.photosOldestFirst[1]))
    #expect(!several.isBestGuess(several.photosOldestFirst[0]))

    var single = try stack(size: 1)
    single.bestGuess = BestGuess(photo: single.photosOldestFirst[0], reasons: [.onlyShot])
    #expect(!single.isBestGuess(single.photosOldestFirst[0]))
  }

  @Test func reasonsReadAsOneLine() {
    let photo = PhotoMeta(id: "a", date: start, location: nil)
    #expect(BestGuess(photo: photo, reasons: [.clearestFaces, .sharpest]).reasonsText == "clearest faces · sharpest")
  }
}
