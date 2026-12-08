import CoreML
import Observation
import SwiftData
import Vision

/// Each moment's photos sorted into stacks of near-duplicates, each with a best guess, found with
/// Vision on the device. Saved with SwiftData, so a moment whose photos haven't changed gets its
/// stacks back at launch without running Vision again.
@Observable
final class PhotoStacks {
  /// Oldest first. A moment's list grows while it's being sorted, as each stack is completed.
  private(set) var stacksByMoment: [Moment.ID: [Stack]] = [:]
  private(set) var momentsBeingSorted: Set<Moment.ID> = []

  /// Kept for the app's lifetime so reloads only look at new photos. Photos Vision couldn't read
  /// have no entry.
  @ObservationIgnored private var featurePrintsByPhoto: [String: FeaturePrintObservation] = [:]
  @ObservationIgnored private var scoresByPhoto: [String: ShotScore] = [:]
  private let library: PhotoLibrary
  @ObservationIgnored private let context: ModelContext

  /// Moments in `stacksByMoment` start out sorted, and Vision only runs for the rest.
  init(library: PhotoLibrary, context: ModelContext, stacksByMoment: [Moment.ID: [Stack]] = [:]) {
    self.library = library
    self.context = context
    self.stacksByMoment = stacksByMoment
  }

  /// Nil until every photo in the moment is sorted, so cover photos don't change while stacks arrive.
  func finishedStacks(for moment: Moment) -> [Stack]? {
    momentsBeingSorted.contains(moment.id) ? nil : stacksByMoment[moment.id]
  }

  func sortedPhotoCount(in moment: Moment) -> Int {
    stacksByMoment[moment.id, default: []].reduce(0) { $0 + $1.photosOldestFirst.count }
  }

  /// One moment at a time. Saved stacks come back first, so moments that haven't changed show
  /// their stacks right away.
  func sortMomentsIfNeeded(_ moments: [Moment]) async {
    let unsaved = moments.filter { needsSorting($0) && !restoreSavedStacks(of: $0) }
    for moment in unsaved where needsSorting(moment) {
      guard !Task.isCancelled else { return }
      await sortPhotosIntoStacks(of: moment)
      saveStacks(of: moment)
    }
  }

  /// Deletes saved stacks of moments that are gone, such as ones older than the photos Sift loads.
  func forgetMoments(otherThan moments: [Moment]) {
    let ids = moments.map(\.id)
    try? context.delete(model: SavedMoment.self, where: #Predicate { !ids.contains($0.id) })
    try? context.save()
  }

  /// False if nothing is saved for the moment, or its photos changed since.
  private func restoreSavedStacks(of moment: Moment) -> Bool {
    let id = moment.id
    let descriptor = FetchDescriptor<SavedMoment>(predicate: #Predicate { $0.id == id })
    guard let stacks = (try? context.fetch(descriptor))?.first?.stacks(for: moment) else { return false }
    stacksByMoment[moment.id] = stacks
    return true
  }

  private func saveStacks(of moment: Moment) {
    let id = moment.id
    try? context.delete(model: SavedMoment.self, where: #Predicate { $0.id == id })
    context.insert(SavedMoment(moment: moment, stacks: stacksByMoment[moment.id, default: []]))
    try? context.save()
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
      await analyzeIfNeeded(photo)
      add(builder.add(photo, visualDistance: visualDistance), to: moment)
    }
    add(builder.finish(), to: moment)
    momentsBeingSorted.remove(moment.id)
  }

  private func add(_ stacks: [Stack], to moment: Moment) {
    guard !stacks.isEmpty else { return }
    let guessed = stacks.map { stack in
      var stack = stack
      stack.bestGuess = BestGuess.pick(from: stack.photosOldestFirst, scores: scoresByPhoto)
      return stack
    }
    // Interleaved stacks can close out of order.
    stacksByMoment[moment.id, default: []].append(contentsOf: guessed)
    stacksByMoment[moment.id]?.sort { $0.startDate < $1.startDate }
  }

  private func visualDistance(_ a: PhotoMeta, _ b: PhotoMeta) -> Double? {
    guard let printA = featurePrintsByPhoto[a.id], let printB = featurePrintsByPhoto[b.id] else { return nil }
    return try? printA.distance(to: printB)
  }

  /// Fetches the photo once for both the feature print and the score.
  private func analyzeIfNeeded(_ photo: PhotoMeta) async {
    guard featurePrintsByPhoto[photo.id] == nil || scoresByPhoto[photo.id] == nil,
      let image = await library.analysisImage(for: photo.id)
    else { return }
    let (featurePrint, score) = await Self.analyzeOffMainThread(image)
    featurePrintsByPhoto[photo.id] = featurePrint
    scoresByPhoto[photo.id] = score
  }

  @concurrent private static func analyzeOffMainThread(_ image: CGImage) async -> (FeaturePrintObservation?, ShotScore?)
  {
    var printRequest = GenerateImageFeaturePrintRequest()
    var faceRequest = DetectFaceCaptureQualityRequest()
    #if targetEnvironment(simulator)
      // The simulator can't run Vision's models on their default device ("Failed to create
      // espresso context"). Phones use the Neural Engine. Face capture quality fails on every
      // simulator device, so shots there are scored on sharpness only.
      let cpu = MLComputeDevice.allComputeDevices.first { if case .cpu = $0 { true } else { false } }
      printRequest.setComputeDevice(cpu, for: .main)
      faceRequest.setComputeDevice(cpu, for: .main)
    #endif
    let featurePrint = try? await printRequest.perform(on: image)
    let faces = (try? await faceRequest.perform(on: image)) ?? []
    let score = Sharpness.score(of: image).map { ShotScore(sharpness: $0, faceQuality: faceQuality(from: faces)) }
    return (featurePrint, score)
  }

  /// The worst face's quality, ignoring faces smaller than 1% of the photo (people in the
  /// background). Nil when there are no such faces.
  nonisolated private static func faceQuality(from faces: [FaceObservation]) -> Double? {
    faces
      .filter { $0.boundingBox.width * $0.boundingBox.height >= 0.01 }
      .compactMap { $0.captureQuality.map { Double($0.score) } }
      .min()
  }
}
