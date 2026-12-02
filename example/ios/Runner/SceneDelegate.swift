import Flutter
import UIKit

/// Scene lifecycle entry point required by iOS 26 / Xcode 27.
///
/// UIKit stops an app that still launches only through `AppDelegate`.
/// Subclass `FlutterSceneDelegate` so Flutter and plugins keep receiving
/// scene callbacks (`openURL`, lifecycle, and so on). The class name is
/// wired in `Info.plist` under `UIApplicationSceneManifest`.
///
/// This file must stay in the Runner target's Compile Sources
/// (`project.pbxproj`). Info.plist names `SceneDelegate`, but Xcode only
/// ships classes that are members of the target. If this file is on disk
/// and missing from the target, iOS cannot create the scene: the process
/// exits during launch, the console shows
/// "an error occurred during a scene snapshotting operation", and Flutter
/// then fails with `DevFSException(Service disconnected)`.
class SceneDelegate: FlutterSceneDelegate {}
