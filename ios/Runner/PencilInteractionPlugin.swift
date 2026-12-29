import Flutter
import UIKit

/// Bridges `UIPencilInteraction` double-taps to the Flutter editor.
final class PencilInteractionPlugin: NSObject, FlutterPlugin {
  static let channelName = "com.adilhanney.saber/pencil_interaction"

  private let channel: FlutterMethodChannel
  private weak var attachedView: UIView?
  private var pencilInteraction: UIPencilInteraction?

  private init(channel: FlutterMethodChannel) {
    self.channel = channel
    super.init()

    NotificationCenter.default.addObserver(
      self,
      selector: #selector(attachToKeyWindow),
      name: UIWindow.didBecomeKeyNotification,
      object: nil
    )
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(attachToKeyWindow),
      name: UIApplication.didBecomeActiveNotification,
      object: nil
    )
    attachToKeyWindow()
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = PencilInteractionPlugin(channel: channel)
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isSupported":
      result(attachedView != nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @objc private func attachToKeyWindow() {
    guard let view = Self.keyWindow()?.rootViewController?.view else { return }
    guard attachedView !== view else { return }

    if let oldInteraction = pencilInteraction, let oldView = attachedView {
      oldView.removeInteraction(oldInteraction)
    }

    let interaction = UIPencilInteraction(delegate: self)
    interaction.isEnabled = true
    view.addInteraction(interaction)
    pencilInteraction = interaction
    attachedView = view
  }

  private static func keyWindow() -> UIWindow? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    return windows.first(where: { $0.isKeyWindow }) ?? windows.first
  }

  private func notifyDoubleTap() {
    channel.invokeMethod("onPencilDoubleTap", arguments: nil)
  }
}

extension PencilInteractionPlugin: UIPencilInteractionDelegate {
  @available(iOS 17.5, *)
  func pencilInteraction(
    _ interaction: UIPencilInteraction,
    didReceiveTap tap: UIPencilInteraction.Tap
  ) {
    // A double-tap is a discrete interaction, delivered in the ended phase.
    guard tap.phase == .ended else { return }
    notifyDoubleTap()
  }

  func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
    notifyDoubleTap()
  }
}
