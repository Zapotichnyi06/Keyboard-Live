import UIKit

@MainActor
final class KeyboardViewController: UIInputViewController {
    enum KeyboardPage {
        case letters
        case numbers
        case symbols
    }

    enum ShiftState {
        case lowercase
        case uppercase
        case capsLocked

        var usesUppercase: Bool {
            self != .lowercase
        }
    }

    let keyboardStack = UIStackView()
    let toastLabel = UILabel()
    let translateButton = UIButton(type: .system)
    let languageButton = UIButton(type: .system)
    let translationSpinner = UIActivityIndicatorView(style: .medium)
    let keySpacing: CGFloat = 6
    let functionalKeyWidth: CGFloat = 32

    var activeLayout = AppSettings.keyboardLanguage
    var targetLanguage = AppSettings.targetLanguage
    var translationStyle = AppSettings.translationStyle
    var selectedProvider = AppSettings.provider
    var copy = AppCopy(language: AppSettings.interfaceLanguage)
    var activePage: KeyboardPage = .letters
    var shiftState: ShiftState = .uppercase
    var previousShiftTapTime: TimeInterval = 0
    weak var shiftButton: UIButton?
    let translator = TranslationCoordinator()
    let credentials: CredentialStore = KeychainCredentialStore()
    let previewView = TranslationPreviewView()
    let cancelButton = UIButton(type: .system)
    let undoButton = UIButton(type: .system)
    var heightConstraint: NSLayoutConstraint!
    var keyboardTopConstraint: NSLayoutConstraint!
    var preferences = AppSettings.snapshot
    var requestSnapshot: DocumentSnapshot?
    var previewTranslation: String?
    var undo: TranslationUndo?
    var lastSpaceTime: TimeInterval?
    var lastSpaceSnapshot: DocumentSnapshot?
    var isApplyingText = false
    var manualShift = false
    var deleteRepeatTask: Task<Void, Never>?
    var toastTask: Task<Void, Never>?

    override func viewDidLoad() {
        super.viewDidLoad()
        loadPreferences()
        configureInterface()
        rebuildKeyboard()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadPreferencesIfNeeded()
        synchronizeCapitalization()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        cancelTranslation()
        stopDeleting()
        toastTask?.cancel()
        toastLabel.alpha = 0
        undo = nil
        updateActions()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        documentDidChange()
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        documentDidChange()
    }

    deinit {
        deleteRepeatTask?.cancel()
        toastTask?.cancel()
    }

    func makeLanguageMenus() -> [UIMenuElement] {
        let sourceActions = SupportedLanguage.allCases.map { language in
            UIAction(title: language.nativeName, state: language == activeLayout ? .on : .off) { [weak self] _ in
                guard let self else { return }
                self.reloadPreferencesIfNeeded()
                AppSettings.saveLanguages(keyboard: language, target: self.targetLanguage)
                self.reloadPreferencesIfNeeded()
            }
        }
        let targetActions = SupportedLanguage.allCases.filter { $0 != activeLayout }.map { language in
            UIAction(title: language.nativeName, state: language == targetLanguage ? .on : .off) { [weak self] _ in
                guard let self else { return }
                self.reloadPreferencesIfNeeded()
                AppSettings.saveLanguages(keyboard: self.activeLayout, target: language)
                self.reloadPreferencesIfNeeded()
            }
        }
        let styleActions = TranslationStyle.allCases.map { style in
            UIAction(title: copy.text(style.titleKey), state: style == translationStyle ? .on : .off) { [weak self] _ in
                guard let self else { return }
                AppSettings.translationStyle = style
                self.reloadPreferencesIfNeeded()
            }
        }
        return [
            UIMenu(title: copy.text(.keyboardLanguage), children: sourceActions),
            UIMenu(title: copy.text(.translateTo), children: targetActions),
            UIMenu(title: copy.text(.communicationStyle), children: styleActions)
        ]
    }

    func updateLanguageButton() {
        var configuration = languageButton.configuration
        configuration?.title = "\(activeLayout.shortName) → \(targetLanguage.shortName)"
        configuration?.titleTextAttributesTransformer = .init { attributes in
            var updated = attributes
            updated.font = .systemFont(ofSize: 12, weight: .medium)
            return updated
        }
        languageButton.configuration = configuration
        languageButton.accessibilityLabel =
            "\(copy.text(.keyboardLanguage)): \(activeLayout.nativeName). \(copy.text(.translateTo)): \(targetLanguage.nativeName). \(copy.text(.communicationStyle)): \(copy.text(translationStyle.titleKey))"
    }

    func loadPreferences() {
        preferences = AppSettings.snapshot
        activeLayout = AppSettings.keyboardLanguage
        targetLanguage = AppSettings.targetLanguage
        translationStyle = AppSettings.translationStyle
        selectedProvider = AppSettings.provider
        copy = AppCopy(language: AppSettings.interfaceLanguage)
    }

    func reloadPreferencesIfNeeded() {
        guard preferences != AppSettings.snapshot else { return }
        stopDeleting()
        cancelTranslation()
        loadPreferences()
        updateTranslationButtonAccessibility()
        updateLanguageButton()
        activePage = .letters
        manualShift = false
        synchronizeCapitalization()
        rebuildKeyboard()
    }

    func updateTranslationButtonAccessibility() {
        translateButton.accessibilityLabel =
            "\(copy.text(.translateAccessibility)) \(activeLayout.shortName) \(targetLanguage.shortName)"
    }

    @objc func insertCharacter(_ sender: AlternateKeyButton) {
        guard let character = sender.inputCharacter else { return }
        prepareForTyping()
        textDocumentProxy.insertText(character)
        resetTemporaryShift()
        synchronizeCapitalization()
    }

    @objc func insertSpace() {
        let now = CACurrentMediaTime()
        let elapsed = lastSpaceTime.map { now - $0 }
        prepareForTyping(resetSpace: false)
        if KeyboardTyping.shouldInsertPeriod(before: textDocumentProxy.documentContextBeforeInput,
                                             elapsed: elapsed, enabled: preferences.doubleSpacePeriod) {
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(". ")
            lastSpaceTime = nil
        } else {
            textDocumentProxy.insertText(" ")
            lastSpaceTime = now
        }
        lastSpaceSnapshot = currentDocument
        synchronizeCapitalization()
    }

    @objc func insertReturn() {
        prepareForTyping()
        textDocumentProxy.insertText("\n")
        manualShift = false
        synchronizeCapitalization()
    }

    @objc func startDeleting() {
        prepareForTyping()
        textDocumentProxy.deleteBackward()
        synchronizeCapitalization()
        stopDeleting()
        deleteRepeatTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(430))
                while !Task.isCancelled {
                    guard let self else { return }
                    self.textDocumentProxy.deleteBackward()
                    self.synchronizeCapitalization()
                    try await Task.sleep(for: .milliseconds(75))
                }
            } catch { /* Cancellation ends the repeat immediately. */ }
        }
    }

    @objc func stopDeleting() {
        deleteRepeatTask?.cancel()
        deleteRepeatTask = nil
    }

    @objc func toggleShift() {
        manualShift = true
        let now = CACurrentMediaTime()
        if now - previousShiftTapTime < 0.35 {
            shiftState = .capsLocked
        } else {
            shiftState = shiftState == .lowercase ? .uppercase : .lowercase
        }
        previousShiftTapTime = now
        rebuildKeyboard()
    }

    @objc func toggleLettersAndNumbers() {
        activePage = activePage == .letters ? .numbers : .letters
        if activePage == .letters {
            shiftState = .lowercase
        }
        rebuildKeyboard()
    }

    @objc func showNumbers() {
        activePage = .numbers
        rebuildKeyboard()
    }

    @objc func showSymbols() {
        activePage = .symbols
        rebuildKeyboard()
    }

    func resetTemporaryShift() {
        guard activePage == .letters, shiftState == .uppercase else { return }
        shiftState = .lowercase
        manualShift = false
        refreshLetterKeyCase()
    }

    var currentDocument: DocumentSnapshot {
        ProxyDocument(proxy: textDocumentProxy).snapshot
    }

    func documentDidChange() {
        guard !isApplyingText else { return }
        reloadPreferencesIfNeeded()
        let current = currentDocument
        if let snapshot = requestSnapshot, snapshot != current { cancelTranslation() }
        if let undo, !undo.canRestore(in: current) { self.undo = nil }
        if lastSpaceSnapshot != current { lastSpaceTime = nil; lastSpaceSnapshot = nil }
        manualShift = false
        synchronizeCapitalization()
        updateActions()
    }

    func prepareForTyping(resetSpace: Bool = true) {
        cancelTranslation()
        undo = nil
        if resetSpace { lastSpaceTime = nil; lastSpaceSnapshot = nil }
        updateActions()
    }

    func synchronizeCapitalization() {
        guard activePage == .letters, shiftState != .capsLocked, !manualShift else { return }
        let mode: KeyboardCapitalizationMode
        switch textDocumentProxy.autocapitalizationType ?? .sentences {
        case .none: mode = .none
        case .words: mode = .words
        case .sentences: mode = .sentences
        case .allCharacters: mode = .allCharacters
        @unknown default: mode = .sentences
        }
        shiftState = KeyboardTyping.shouldCapitalize(textDocumentProxy.documentContextBeforeInput,
                                                     enabled: preferences.autoCapitalization, mode: mode)
            ? .uppercase : .lowercase
        refreshLetterKeyCase()
    }

    @objc func translateCurrentText() {
        if translator.isTranslating { cancelTranslation(); return }
        reloadPreferencesIfNeeded()
        guard hasFullAccess else { showToast(copy.text(.fullAccessRequired), error: true); return }
        let snapshot = currentDocument
        guard let source = snapshot.source,
              !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            showToast(copy.text(.noText), error: true); return
        }
        do {
            guard let key = try credentials.read(for: selectedProvider), !key.isEmpty else {
                showToast(copy.missingKeyMessage(for: selectedProvider), error: true); return
            }
            let request = TranslationRequest(text: source, provider: selectedProvider,
                                             model: preferences.model, source: activeLayout,
                                             target: targetLanguage, style: translationStyle)
            try request.validate()
            cancelTranslation()
            undo = nil
            requestSnapshot = snapshot
            setTranslating(true)
            translator.start(request, apiKey: key) { [weak self] result in
                guard let self else { return }
                self.reloadPreferencesIfNeeded()
                guard self.requestSnapshot == snapshot else { return }
                self.setTranslating(false)
                guard self.hasFullAccess, snapshot.canReplace(in: self.currentDocument) else {
                    self.cancelTranslation()
                    self.showToast(self.copy.text(.textChanged), error: true)
                    return
                }
                switch result {
                case .success(let output):
                    if self.preferences.preview {
                        self.previewTranslation = output
                        self.previewView.show(original: source, translation: output, copy: self.copy)
                        self.keyboardTopConstraint.constant = 180
                        self.heightConstraint.constant = 446
                    } else { self.applyTranslation(output, snapshot: snapshot) }
                case .failure(let error):
                    self.cancelTranslation()
                    self.showToast((error as? TranslationServiceError)?.localizedDescription(using: self.copy)
                                   ?? self.copy.text(.translationFailed), error: true)
                }
            }
            updateActions()
        } catch {
            showToast((error as? TranslationServiceError)?.localizedDescription(using: copy)
                      ?? copy.storageMessage(for: error), error: true)
        }
    }

    func applyPreview() {
        reloadPreferencesIfNeeded()
        guard let output = previewTranslation, let snapshot = requestSnapshot else { return }
        applyTranslation(output, snapshot: snapshot)
    }

    func applyTranslation(_ output: String, snapshot: DocumentSnapshot) {
        isApplyingText = true
        defer { isApplyingText = false }
        do {
            undo = try DocumentEditor(document: ProxyDocument(proxy: textDocumentProxy)).apply(output, to: snapshot)
        } catch {
            cancelTranslation()
            showToast(copy.text(.textChanged), error: true)
            return
        }
        cancelTranslation()
        lastSpaceTime = nil
        manualShift = false
        synchronizeCapitalization()
        updateActions()
    }

    @objc func restoreOriginal() {
        guard let undo, undo.canRestore(in: currentDocument) else {
            self.undo = nil
            updateActions()
            return
        }
        isApplyingText = true
        defer { isApplyingText = false }
        do {
            try DocumentEditor(document: ProxyDocument(proxy: textDocumentProxy)).restore(undo)
        } catch {
            showToast(copy.text(.textChanged), error: true)
        }
        self.undo = nil
        lastSpaceTime = nil
        synchronizeCapitalization()
        updateActions()
    }

    @objc func cancelTranslationTapped() { cancelTranslation() }

    func cancelTranslation() {
        translator.cancel()
        requestSnapshot = nil
        previewTranslation = nil
        previewView.clear()
        keyboardTopConstraint?.constant = 0
        heightConstraint?.constant = 266
        setTranslating(false)
    }

    func setTranslating(_ translating: Bool) {
        translateButton.accessibilityLabel = translating ? copy.feature(.cancel) : copy.text(.translateAccessibility)
        var configuration = translateButton.configuration
        configuration?.image = translating ? nil : UIImage(systemName: "character.book.closed")
        translateButton.configuration = configuration
        if translating { translationSpinner.startAnimating() }
        else { translationSpinner.stopAnimating() }
        cancelButton.isHidden = !translating
        updateActions()
    }

    func updateActions() {
        cancelButton.setTitle(copy.feature(.cancel), for: .normal)
        cancelButton.isHidden = !translator.isTranslating
        undoButton.setTitle(copy.feature(.undo), for: .normal)
        undoButton.isHidden = undo == nil
        undoButton.accessibilityLabel = copy.feature(.undo)
    }

    func showToast(_ text: String, error: Bool) {
        toastTask?.cancel()
        toastLabel.text = "  \(error ? "⚠︎ " : "")\(text)  "
        toastLabel.backgroundColor = UIColor(white: 0.2, alpha: 1)
        UIView.animate(withDuration: 0.15) {
            self.toastLabel.alpha = 1
        }

        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            UIView.animate(withDuration: 0.18) {
                self?.toastLabel.alpha = 0
            }
        }
    }
}
