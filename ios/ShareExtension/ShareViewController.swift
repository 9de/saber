import flutter_sharing_intent

/// Receives shared PDFs and images through `NSItemProvider`, copies them into
/// the App Group container, and hands them off to the host app.
final class ShareExtensionViewController: FSIShareViewController {
  private var didWarnAboutMissingAppGroup = false

  override func viewDidAppear(_ animated: Bool) {
    // Without the App Group entitlement the extension has nowhere to copy the
    // shared files. Show a clear message instead of silently doing nothing.
    if sharedContainerURL == nil {
      guard !didWarnAboutMissingAppGroup else { return }
      didWarnAboutMissingAppGroup = true
      let alert = UIAlertController(
        title: "Can't share to Saber",
        message: "The App Group container isn't available in this build. "
          + "Make sure both Saber and the ShareExtension are signed with "
          + "the App Groups capability for group.com.adilhanney.saber.",
        preferredStyle: .alert
      )
      alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
        self?.extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
      })
      present(alert, animated: true)
      return
    }
    super.viewDidAppear(animated)
  }

  override func shouldAutoRedirect() -> Bool {
    return true
  }

  override var hostAppNotOpenedMessage: String {
    return "Saved to Saber. Open Saber to continue."
  }
}
