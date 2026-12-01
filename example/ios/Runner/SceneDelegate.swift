import Flutter
import UIKit

/// Scene lifecycle entry point required by iOS 26 / Xcode 27.
///
/// UIKit stops an app that still launches only through `AppDelegate`.
/// Subclass `FlutterSceneDelegate` so Flutter and plugins keep receiving
/// scene callbacks (`openURL`, lifecycle, and so on). The class name is
/// wired in `Info.plist` under `UIApplicationSceneManifest`.
class SceneDelegate: FlutterSceneDelegate {}
