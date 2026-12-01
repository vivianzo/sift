import CoreML
import Observation
import Vision

/// Each moment's photos sorted into stacks of near-duplicates, found with Vision on the device.
@Observable
final class PhotoStacks {
  /// Oldest first. A moment's list grows while it's being sorted, as each stack is completed.
  private(set) var stacksByMoment: [Moment.ID: [Stack]] = [:]
  private(set) var momentsBeingSorted: Set<Moment.ID> = []

  /// Kept for the app's lifetime so reloads only look at new photos. Photos Vision couldn't read
  /// have no entry.
  @ObservationIgnored private var featurePrintsByPhoto: [String: FeaturePrintObservation] = [:]
  private let library: PhotoLibrary

  /// Moments in `stacksByMoment` start out sorted, and Vision only runs for the rest.
  init(library: PhotoLibrary, stacksByMoment: [Moment.ID: [Stack]] = [:]) {
    self.library = library
    self.stacksByMoment = stacksByMoment
  }

  /// Nil until every photo in the moment is sorted, so cover photos don't change while stacks arrive.
  func finishedStacks(for moment: Moment) -> [Stack]? {
    momentsBeingSorted.contains(moment.id) ? nil : stacksByMoment[moment.id]
  }

  func sortedPhotoCount(in moment: Moment) -> Int {
    stacksByMoment[moment.id, default: []].reduce(0) { $0 + $1.photosOldestFirst.count }
  }

  /// One moment at a time.
  func sortMomentsIfNeeded(_ moments: [Moment]) async {
    for moment in moments where needsSorting(moment) {
      guard !Task.isCancelled else { return }
      await sortPhotosIntoStacks(of: moment)
    }
  }

  /// False while the moment is being sorted, or once it's sorted and its photos haven't changed.
  private func needsSorting(_ moment: Moment) -> Bool {
    guard !momentsBeingSorted.contains(moment.id) else { return false }
    guard let sortedIDs = stacksByMoment[moment.id]?.flatMap(\.photosOldestFirst).map(\.id) else { return true }
    return Set(sortedIDs) != Set(moment.photos.map(\.id))
  }

  private func sortPhotosIntoStacks(of moment: Moment) async {
    momentsBeingSorted.insert(moment.id)
    stacksByMoment[moment.id] = []
    var builder = StackBuilder()
    for photo in moment.photos {
      await loadFeaturePrintIfNeeded(for: photo)
      add(builder.add(photo, visualDistance: visualDistance), to: moment)
    }
    add(builder.finish(), to: moment)
    momentsBeingSorted.remove(moment.id)
  }

  private func add(_ stacks: [Stack], to moment: Moment) {
    guard !stacks.isEmpty else { return }
    // Interleaved stacks can close out of order.
    stacksByMoment[moment.id, default: []].append(contentsOf: stacks)
    stacksByMoment[moment.id]?.sort { $0.startDate < $1.startDate }
  }

  private func visualDistance(_ a: PhotoMeta, _ b: PhotoMeta) -> Double? {
    guard let printA = featurePrintsByPhoto[a.id], let printB = featurePrintsByPhoto[b.id] else { return nil }
    return try? printA.distance(to: printB)
  }

  private func loadFeaturePrintIfNeeded(for photo: PhotoMeta) async {
    guard featurePrintsByPhoto[photo.id] == nil, let image = await library.analysisImage(for: photo.id) else { return }
    featurePrintsByPhoto[photo.id] = await Self.featurePrintOffMainThread(of: image)
  }

  @concurrent private static func featurePrintOffMainThread(of image: CGImage) async -> FeaturePrintObservation? {
    var request = GenerateImageFeaturePrintRequest()
    #if targetEnvironment(simulator)
      // The simulator can't run Vision's model on its default device ("Failed to create espresso
      // context"), so every photo would end up alone. Phones use the Neural Engine.
      let cpu = MLComputeDevice.allComputeDevices.first { if case .cpu = $0 { true } else { false } }
      request.setComputeDevice(cpu, for: .main)
    #endif
    return try? await request.perform(on: image)
  }
}
