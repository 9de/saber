import flutter_sharing_intent

/// Receives shared PDFs and images through `NSItemProvider`, copies them into
/// the App Group container, and hands them off to the host app.
final class ShareExtensionViewController: FSIShareViewController {
  override func shouldAutoRedirect() -> Bool {
    return true
  }

  override var hostAppNotOpenedMessage: String {
    return "Saved to Saber. Open Saber to continue."
  }
}
