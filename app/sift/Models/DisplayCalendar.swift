import Foundation

/// The calendar, time zone, and language for every date, time, and distance shown in the app.
nonisolated struct DisplayCalendar: Sendable {
  let calendar: Calendar

  static var current: DisplayCalendar { DisplayCalendar(calendar: .autoupdatingCurrent) }

  /// "Thu, Nov 5"
  func day(of date: Date) -> String {
    date.formatted(style.weekday(.abbreviated).month(.abbreviated).day())
  }

  /// "8:42 PM"
  func time(of date: Date) -> String {
    date.formatted(style.hour().minute())
  }

  /// "2 hr, 52 min", to the minute.
  func duration(_ seconds: TimeInterval) -> String {
    Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
  }

  /// "500 ft" or "150 m", in the units the region uses for short distances.
  func distance(meters: Double) -> String {
    Measurement(value: meters, unit: UnitLength.meters).formatted(
      .measurement(width: .abbreviated, usage: .road).locale(locale))
  }

  /// "Thursday evening"
  func weekdayAndPartOfDay(of date: Date) -> String {
    let partOfDay = PartOfDay(hour: calendar.component(.hour, from: date))
    return "\(date.formatted(style.weekday(.wide))) \(partOfDay.rawValue)"
  }

  private var style: Date.FormatStyle {
    var style = Date.FormatStyle(date: .omitted, time: .omitted)
    style.calendar = calendar
    style.timeZone = calendar.timeZone
    style.locale = locale
    return style
  }

  private var locale: Locale { calendar.locale ?? .current }
}
