import Flutter
import Testing
import UIKit

struct RunnerTests {
  @Test @MainActor
  func applicationUsesFlutterHost() {
    #expect(UIApplication.shared.delegate is FlutterAppDelegate)
  }
}
