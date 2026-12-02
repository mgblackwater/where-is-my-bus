import ActivityKit
import BackgroundTasks
import CoreLocation
import Flutter
import UIKit
import WidgetKit

/// Small native helpers the Dart side calls on channel
/// "whereismybus/native":
/// - setActivityStaleDate: moves a Live Activity's stale date to 3 min after
///   the latest fetch (the live_activities plugin sets it only on create);
/// - scheduleRefresh / cancelRefresh: ask iOS for background time
///   (BGAppRefreshTask) only while an arrival alert is running. iOS decides
///   if and when it runs; nothing depends on it.
final class NativeBridge: NSObject {
  static let refreshTaskId = "sg.whereismybus.refresh"
  static let shared = NativeBridge()

  private var channel: FlutterMethodChannel?
  /// CLBackgroundActivitySession (iOS 17+) during a get-off alert.
  private var backgroundActivity: AnyObject?

  /// Must be called before the app finishes launching.
  func registerBackgroundTask() {
    BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.refreshTaskId, using: nil) {
      [weak self] task in
      self?.handle(task as! BGAppRefreshTask)
    }
  }

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "whereismybus/native", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    self.channel = channel
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "setActivityStaleDate":
      guard let args = call.arguments as? [String: Any],
            let id = args["activityId"] as? String,
            let ms = (args["staleDateMs"] as? NSNumber)?.doubleValue else {
        result(FlutterError(code: "ARGS", message: "activityId and staleDateMs needed", details: nil))
        return
      }
      setStaleDate(activityId: id, staleDate: Date(timeIntervalSince1970: ms / 1000))
      result(nil)
    case "scheduleRefresh":
      scheduleRefresh()
      result(nil)
    case "startBackgroundActivity":
      if #available(iOS 17.0, *), backgroundActivity == nil {
        backgroundActivity = CLBackgroundActivitySession()
      }
      result(nil)
    case "stopBackgroundActivity":
      if #available(iOS 17.0, *) {
        (backgroundActivity as? CLBackgroundActivitySession)?.invalidate()
      }
      backgroundActivity = nil
      result(nil)
    case "favouritesChanged":
      // Siri phrases like "Next 961 in …" use the saved buses.
      BusShortcuts.updateAppShortcutParameters()
      if #available(iOS 18.0, *) {
        ControlCenter.shared.reloadAllControls()
      }
      result(nil)
    case "cancelRefresh":
      BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.refreshTaskId)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func setStaleDate(activityId: String, staleDate: Date) {
    guard #available(iOS 16.2, *) else { return }
    Task {
      for activity in Activity<LiveActivitiesAppAttributes>.activities where activity.id == activityId {
        await activity.update(ActivityContent(state: activity.content.state, staleDate: staleDate))
      }
    }
  }

  private func scheduleRefresh() {
    let request = BGAppRefreshTaskRequest(identifier: Self.refreshTaskId)
    request.earliestBeginDate = Date(timeIntervalSinceNow: 5 * 60)
    try? BGTaskScheduler.shared.submit(request)
  }

  private func handle(_ task: BGAppRefreshTask) {
    // Ask for the next one first; Dart cancels it when no alert is left.
    scheduleRefresh()
    guard let channel else {
      task.setTaskCompleted(success: false)
      return
    }
    task.expirationHandler = { task.setTaskCompleted(success: false) }
    DispatchQueue.main.async {
      channel.invokeMethod("backgroundRefresh", arguments: nil) { _ in
        task.setTaskCompleted(success: true)
      }
    }
  }
}
