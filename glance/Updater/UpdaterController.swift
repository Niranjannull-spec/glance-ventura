import Combine

/// Ventura port: auto-update removed, since upstream releases require macOS 15 and would replace this build.
@MainActor
final class UpdaterController: ObservableObject {
    @Published private(set) var canCheckForUpdates = false
    var automaticallyChecksForUpdates: Bool { get { false } set {} }
    var isPresentingUpdateUI: Bool { false }
    func start() {}
    func checkForUpdates() {}
}
