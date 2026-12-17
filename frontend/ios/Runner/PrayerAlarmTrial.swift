import AlarmKit
import AVFAudio
import Flutter
import SwiftUI

/// A single opt-in physical-device trial. It never alters scheduled prayer reminders.
enum PrayerAlarmTrial {
  static func register(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "sajdaway/alarm_trial", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard #available(iOS 26, *) else { result(false); return }
      if call.method == "supported" { result(true); return }
      Task { @MainActor in
        do {
          switch call.method {
          case "schedule": try await Trial.schedule(); result(true)
          case "cancel": try Trial.cancel(); result(true)
          default: result(FlutterMethodNotImplemented)
          }
        } catch {
          result(FlutterError(code: "alarm_trial", message: error.localizedDescription, details: nil))
        }
      }
    }
  }
}

@available(iOS 26, *)
private enum Trial {
  struct Metadata: AlarmMetadata {}
  static let id = UUID(uuid: (67,197,83,21,88,113,72,153,158,11,40,98,18,110,137,93))
  static let filename = "sajdaway-adhan-154s-v1.caf"

  static func prepareSound() throws {
    let files = FileManager.default
    let sounds = try files.url(for: .libraryDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
      .appendingPathComponent("Sounds", isDirectory: true)
    try files.createDirectory(at: sounds, withIntermediateDirectories: true)
    let output = sounds.appendingPathComponent(filename)
    if files.fileExists(atPath: output.path) { return }
    let key = FlutterDartProject.lookupKey(forAsset: "assets/audio/adhan.mp3")
    guard let source = Bundle.main.url(forResource: key, withExtension: nil) else { throw CocoaError(.fileNoSuchFile) }
    let input = try AVAudioFile(forReading: source)
    let format = input.processingFormat
    guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8192) else { throw CocoaError(.fileReadCorruptFile) }
    let temp = sounds.appendingPathComponent(UUID().uuidString + ".caf")
    defer { try? files.removeItem(at: temp) }
    do {
      let file = try AVAudioFile(forWriting: temp, settings: [
        AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: format.sampleRate,
        AVNumberOfChannelsKey: format.channelCount, AVLinearPCMBitDepthKey: 16,
        AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false
      ])
      while input.framePosition < input.length {
        try input.read(into: buffer)
        guard buffer.frameLength > 0 else { throw CocoaError(.fileReadCorruptFile) }
        try file.write(from: buffer)
      }
    }
    try files.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: temp.path)
    try files.moveItem(at: temp, to: output)
  }

  static func cancel() throws {
    if try AlarmManager.shared.alarms.contains(where: { $0.id == id }) {
      try AlarmManager.shared.cancel(id: id)
    }
  }

  @MainActor static func schedule() async throws {
    let manager = AlarmManager.shared
    guard try await manager.requestAuthorization() == .authorized else {
      throw NSError(domain: "SajdaWay", code: 1, userInfo: [NSLocalizedDescriptionKey: "Autorisez les alarmes de SajdaWay dans les réglages de l’iPhone."])
    }
    try await Task.detached(priority: .userInitiated) { try prepareSound() }.value
    let alert: AlarmPresentation.Alert
    if #available(iOS 26.1, *) { alert = .init(title: "Adhan · essai") }
    else { alert = .init(title: "Adhan · essai", stopButton: .init(text: "Arrêter", textColor: .white, systemImageName: "stop.fill")) }
    let attributes = AlarmAttributes<Metadata>(presentation: .init(alert: alert), tintColor: .teal)
    try cancel()
    _ = try await manager.schedule(id: id, configuration: .alarm(
      schedule: .fixed(Date().addingTimeInterval(30)), attributes: attributes, sound: .named(filename)))
  }
}
