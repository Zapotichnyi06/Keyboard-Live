import UIKit

private final class AlternateKeyButton: UIButton {
    var inputCharacter: String?
    var alternateCharacter: String?

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -3, dy: -4).contains(point)
    }
}

private extension SupportedLanguage {
    var letterRows: [[String]] {
        switch self {
        case .english:
            return [
                Array("qwertyuiop").map(String.init),
                Array("asdfghjkl").map(String.init),
                Array("zxcvbnm").map(String.init) + [",", "."]
            ]
        case .french:
            return [
                Array("azertyuiop").map(String.init),
                Array("qsdfghjklm").map(String.init),
                Array("wxcvbn").map(String.init) + [",", "?", "!"]
            ]
        case .russian:
            return [
                Array("йцукенгшщзх").map(String.init),
                Array("фывапролджэ").map(String.init),
                Array("ячсмитьбю").map(String.init)
            ]
        case .ukrainian:
            return [
                Array("йцукенгшщзхї").map(String.init),
                Array("фівапролджє").map(String.init),
                Array("ячсмитьбю").map(String.init)
            ]
        }
    }

    func alternate(for character: String) -> String? {
        switch (self, character.lowercased()) {
        case (.russian, "е"): return "ё"
        case (.russian, "ь"): return "ъ"
        case (.ukrainian, "г"): return "ґ"
        case (.french, "a"): return "à"
        case (.french, "c"): return "ç"
        case (.french, "e"): return "é"
        case (.french, "i"): return "î"
        case (.french, "o"): return "ô"
        case (.french, "u"): return "ù"
        default: return nil
        }
    }
}

@MainActor
final class KeyboardViewController: UIInputViewController {
    private enum KeyboardPage {
        case letters
        case numbers
        case symbols
    }

    private enum ShiftState {
        case lowercase
        case uppercase
        case capsLocked

        var usesUppercase: Bool {
            self != .lowercase
        }
    }

    private let keyboardStack = UIStackView()
    private let toastLabel = UILabel()
    private let translateButton = UIButton(type: .system)
    private let translationSpinner = UIActivityIndicatorView(style: .medium)
    private let keySpacing: CGFloat = 6
    private let functionalKeyWidth: CGFloat = 32

    private var activeLayout = AppSettings.keyboardLanguage
    private var targetLanguage = AppSettings.targetLanguage
    private var selectedProvider = AppSettings.provider
    private var copy = AppCopy(language: AppSettings.interfaceLanguage)
    private var activePage: KeyboardPage = .letters
    private var shiftState: ShiftState = .uppercase
    private var previousShiftTapTime: TimeInterval = 0
    private weak var shiftButton: UIButton?
    private var translationTask: Task<Void, Never>?
    private var deleteRepeatTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?

    override func viewDidLoad() {
        super.viewDidLoad()
        loadPreferences()
        configureInterface()
        rebuildKeyboard()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadPreferencesIfNeeded()
    }

    deinit {
        translationTask?.cancel()
        deleteRepeatTask?.cancel()
        toastTask?.cancel()
    }

    private func configureInterface() {
        view.backgroundColor = keyboardBackgroundColor

        keyboardStack.axis = .vertical
        keyboardStack.spacing = 9
        keyboardStack.isLayoutMarginsRelativeArrangement = true
        keyboardStack.layoutMargins = UIEdgeInsets(top: 10, left: 6, bottom: 10, right: 6)
        keyboardStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keyboardStack)

        NSLayoutConstraint.activate([
            keyboardStack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keyboardStack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keyboardStack.topAnchor.constraint(equalTo: view.topAnchor),
            keyboardStack.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let heightConstraint = view.heightAnchor.constraint(equalToConstant: 227)
        heightConstraint.priority = .init(999)
        heightConstraint.isActive = true

        configureTranslationButton()
        configureToast()
    }

    private func configureTranslationButton() {
        applyKeyStyle(
            to: translateButton,
            image: UIImage(systemName: "character.book.closed"),
            role: .translation
        )
        updateTranslationButtonAccessibility()
        translateButton.addTarget(self, action: #selector(translateCurrentText), for: .touchUpInside)
        translateButton.widthAnchor.constraint(equalToConstant: 42).isActive = true

        translationSpinner.color = .white
        translationSpinner.hidesWhenStopped = true
        translationSpinner.translatesAutoresizingMaskIntoConstraints = false
        translateButton.addSubview(translationSpinner)
        NSLayoutConstraint.activate([
            translationSpinner.centerXAnchor.constraint(equalTo: translateButton.centerXAnchor),
            translationSpinner.centerYAnchor.constraint(equalTo: translateButton.centerYAnchor)
        ])
    }

    private func loadPreferences() {
        activeLayout = AppSettings.keyboardLanguage
        targetLanguage = AppSettings.targetLanguage
        selectedProvider = AppSettings.provider
        copy = AppCopy(language: AppSettings.interfaceLanguage)
    }

    private func reloadPreferencesIfNeeded() {
        let previousLayout = activeLayout
        let previousTarget = targetLanguage
        let previousProvider = selectedProvider
        let previousLanguage = copy.language
        loadPreferences()

        guard previousLayout != activeLayout ||
                previousTarget != targetLanguage ||
                previousProvider != selectedProvider ||
                previousLanguage != copy.language else {
            return
        }

        updateTranslationButtonAccessibility()
        activePage = .letters
        shiftState = .uppercase
        rebuildKeyboard()
    }

    private func updateTranslationButtonAccessibility() {
        translateButton.accessibilityLabel =
            "\(copy.text(.translateAccessibility)) \(activeLayout.shortName) \(targetLanguage.shortName)"
    }

    private func configureToast() {
        toastLabel.font = .systemFont(ofSize: 13, weight: .medium)
        toastLabel.textColor = .white
        toastLabel.textAlignment = .center
        toastLabel.numberOfLines = 1
        toastLabel.layer.cornerRadius = 14
        toastLabel.layer.masksToBounds = true
        toastLabel.alpha = 0
        toastLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toastLabel)

        NSLayoutConstraint.activate([
            toastLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            toastLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 7),
            toastLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 22),
            toastLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -22),
            toastLabel.heightAnchor.constraint(equalToConstant: 29)
        ])
    }

    private func rebuildKeyboard() {
        keyboardStack.arrangedSubviews.forEach {
            keyboardStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        switch activePage {
        case .letters:
            addLetterRows()
        case .numbers:
            addNumberRows()
        case .symbols:
            addSymbolRows()
        }

        keyboardStack.addArrangedSubview(makeBottomRow())
        view.bringSubviewToFront(toastLabel)
    }

    private func addLetterRows() {
        let rows = activeLayout.letterRows
        let topRow = makeCharacterRow(rows[0], inset: 0)
        let middleRow = makeLetterRow(rows[1])
        let bottomRow = makeLetterActionRow(
            leadingButton: makeShiftButton(),
            characters: rows[2],
            trailingButton: makeDeleteButton()
        )

        keyboardStack.addArrangedSubview(topRow)
        keyboardStack.addArrangedSubview(middleRow.container)
        keyboardStack.addArrangedSubview(bottomRow.container)

        guard let referenceButton = topRow.arrangedSubviews.first else { return }
        (middleRow.buttons + bottomRow.buttons).forEach {
            let constraint = $0.widthAnchor.constraint(equalTo: referenceButton.widthAnchor)
            constraint.priority = .defaultHigh
            constraint.isActive = true
        }
    }

    private func addNumberRows() {
        keyboardStack.addArrangedSubview(makeCharacterRow(Array("1234567890").map(String.init), inset: 0))
        keyboardStack.addArrangedSubview(makeCharacterRow(["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""], inset: 0))
        keyboardStack.addArrangedSubview(makeSideActionRow(
            leadingButton: makeModeButton(title: "#+=", action: #selector(showSymbols)),
            characters: [".", ",", "?", "!", "'"],
            trailingButton: makeDeleteButton()
        ))
    }

    private func addSymbolRows() {
        keyboardStack.addArrangedSubview(makeCharacterRow(["[", "]", "{", "}", "#", "%", "^", "*", "+", "="], inset: 0))
        keyboardStack.addArrangedSubview(makeCharacterRow(["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"], inset: 0))
        keyboardStack.addArrangedSubview(makeSideActionRow(
            leadingButton: makeModeButton(title: "123", action: #selector(showNumbers)),
            characters: [".", ",", "?", "!", "'"],
            trailingButton: makeDeleteButton()
        ))
    }

    private func makeCharacterRow(_ characters: [String], inset: CGFloat) -> UIStackView {
        let row = makeHorizontalStack()
        row.distribution = .fillEqually
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: inset, bottom: 0, trailing: inset)

        characters.forEach { row.addArrangedSubview(makeCharacterButton($0)) }
        return row
    }

    private func makeLetterRow(_ characters: [String]) -> (container: UIView, buttons: [AlternateKeyButton]) {
        let container = UIView()
        let letters = makeHorizontalStack()
        letters.translatesAutoresizingMaskIntoConstraints = false
        let buttons = characters.map(makeCharacterButton)
        buttons.forEach(letters.addArrangedSubview)
        container.addSubview(letters)

        NSLayoutConstraint.activate([
            letters.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            letters.topAnchor.constraint(equalTo: container.topAnchor),
            letters.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        return (container, buttons)
    }

    private func makeLetterActionRow(
        leadingButton: UIButton,
        characters: [String],
        trailingButton: UIButton
    ) -> (container: UIView, buttons: [AlternateKeyButton]) {
        let container = UIView()
        let letters = makeHorizontalStack()
        letters.translatesAutoresizingMaskIntoConstraints = false
        let buttons = characters.map(makeCharacterButton)
        buttons.forEach(letters.addArrangedSubview)

        [leadingButton, letters, trailingButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview($0)
        }

        NSLayoutConstraint.activate([
            leadingButton.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            leadingButton.centerYAnchor.constraint(equalTo: letters.centerYAnchor),
            leadingButton.widthAnchor.constraint(equalToConstant: functionalKeyWidth),
            trailingButton.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            trailingButton.centerYAnchor.constraint(equalTo: letters.centerYAnchor),
            trailingButton.widthAnchor.constraint(equalToConstant: functionalKeyWidth),
            letters.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            letters.topAnchor.constraint(equalTo: container.topAnchor),
            letters.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            letters.leadingAnchor.constraint(greaterThanOrEqualTo: leadingButton.trailingAnchor, constant: 2),
            letters.trailingAnchor.constraint(lessThanOrEqualTo: trailingButton.leadingAnchor, constant: -2)
        ])
        return (container, buttons)
    }

    private func makeSideActionRow(
        leadingButton: UIButton,
        characters: [String],
        trailingButton: UIButton
    ) -> UIStackView {
        let row = makeHorizontalStack()
        let charactersRow = makeHorizontalStack()
        charactersRow.distribution = .fillEqually
        characters.forEach { charactersRow.addArrangedSubview(makeCharacterButton($0)) }

        leadingButton.widthAnchor.constraint(equalToConstant: 46).isActive = true
        trailingButton.widthAnchor.constraint(equalToConstant: 46).isActive = true

        row.addArrangedSubview(leadingButton)
        row.addArrangedSubview(charactersRow)
        row.addArrangedSubview(trailingButton)
        return row
    }

    private func makeBottomRow() -> UIStackView {
        let row = makeHorizontalStack()

        let pageTitle = activePage == .letters ? "123" : "ABC"
        let pageButton = makeModeButton(title: pageTitle, action: #selector(toggleLettersAndNumbers))
        pageButton.widthAnchor.constraint(equalToConstant: 49).isActive = true
        row.addArrangedSubview(pageButton)

        translateButton.removeFromSuperview()
        row.addArrangedSubview(translateButton)

        let spaceButton = UIButton(type: .system)
        applyKeyStyle(to: spaceButton, title: copy.text(.spaceKey), role: .character)
        spaceButton.addTarget(self, action: #selector(insertSpace), for: .touchUpInside)
        row.addArrangedSubview(spaceButton)

        let returnButton = makeFunctionalButton(title: copy.text(.returnKey), highlighted: true)
        returnButton.addTarget(self, action: #selector(insertReturn), for: .touchUpInside)
        returnButton.widthAnchor.constraint(equalToConstant: 67).isActive = true
        row.addArrangedSubview(returnButton)

        return row
    }

    private func makeHorizontalStack() -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = keySpacing
        stack.distribution = .fill
        return stack
    }

    private func makeCharacterButton(_ character: String) -> AlternateKeyButton {
        let button = AlternateKeyButton(type: .system)
        let displayedCharacter = displayCharacter(character)
        button.inputCharacter = displayedCharacter
        applyKeyStyle(to: button, title: displayedCharacter, role: .character)
        button.addTarget(self, action: #selector(insertCharacter(_:)), for: .touchUpInside)

        if activePage == .letters, let alternate = activeLayout.alternate(for: character) {
            button.alternateCharacter = shiftState.usesUppercase ? alternate.uppercased() : alternate
            let longPress = UILongPressGestureRecognizer(target: self, action: #selector(insertAlternateCharacter(_:)))
            longPress.minimumPressDuration = 0.42
            button.addGestureRecognizer(longPress)
        }

        return button
    }

    private func makeShiftButton() -> UIButton {
        let button = makeFunctionalButton(image: UIImage(systemName: shiftImageName))
        button.accessibilityLabel = copy.text(.shiftAccessibility)
        button.addTarget(self, action: #selector(toggleShift), for: .touchUpInside)
        shiftButton = button
        return button
    }

    private func makeDeleteButton() -> UIButton {
        let button = makeFunctionalButton(image: UIImage(systemName: "delete.left"))
        button.accessibilityLabel = copy.text(.deleteAccessibility)
        button.addTarget(self, action: #selector(startDeleting), for: .touchDown)
        button.addTarget(self, action: #selector(stopDeleting), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        return button
    }

    private func makeModeButton(title: String, action: Selector) -> UIButton {
        let button = makeFunctionalButton(title: title)
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    private func makeFunctionalButton(
        title: String? = nil,
        image: UIImage? = nil,
        highlighted: Bool = false
    ) -> UIButton {
        let button = UIButton(type: .system)
        applyKeyStyle(
            to: button,
            title: title,
            image: image,
            role: highlighted ? .returnKey : .functional
        )
        return button
    }

    private enum KeyRole {
        case character
        case functional
        case returnKey
        case translation
    }

    private func applyKeyStyle(
        to button: UIButton,
        title: String? = nil,
        image: UIImage? = nil,
        role: KeyRole
    ) {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.image = image
        configuration.baseForegroundColor = .white
        let normalColor = backgroundColor(for: role)
        let pressedColor = highlightedBackgroundColor(for: role)
        configuration.baseBackgroundColor = normalColor
        configuration.cornerStyle = .fixed
        configuration.background.cornerRadius = 11
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 1, bottom: 0, trailing: 1)
        configuration.titleTextAttributesTransformer = .init { attributes in
            var updated = attributes
            updated.font = role == .character
                ? .systemFont(ofSize: 23, weight: .regular)
                : .systemFont(ofSize: 16, weight: .regular)
            return updated
        }
        button.configuration = configuration
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.78
        button.configurationUpdateHandler = { updatedButton in
            var updatedConfiguration = updatedButton.configuration
            updatedConfiguration?.baseBackgroundColor = updatedButton.isHighlighted ? pressedColor : normalColor
            updatedButton.configuration = updatedConfiguration
        }
        button.heightAnchor.constraint(equalToConstant: 45).isActive = true
    }

    private var keyboardBackgroundColor: UIColor {
        UIColor(red: 0.07, green: 0.08, blue: 0.09, alpha: 1)
    }

    private func backgroundColor(for _: KeyRole) -> UIColor {
        UIColor(red: 0.23, green: 0.24, blue: 0.25, alpha: 1)
    }

    private func highlightedBackgroundColor(for _: KeyRole) -> UIColor {
        UIColor(red: 0.34, green: 0.35, blue: 0.36, alpha: 1)
    }

    private func displayCharacter(_ character: String) -> String {
        guard activePage == .letters, shiftState.usesUppercase else {
            return character
        }
        return character.uppercased()
    }

    private var shiftImageName: String {
        switch shiftState {
        case .lowercase: return "shift"
        case .uppercase: return "shift.fill"
        case .capsLocked: return "capslock.fill"
        }
    }

    private func refreshLetterKeyCase() {
        func refreshButtons(in view: UIView) {
            if let button = view as? AlternateKeyButton,
               let inputCharacter = button.inputCharacter {
                let character = inputCharacter.lowercased()
                let displayedCharacter = displayCharacter(character)
                button.inputCharacter = displayedCharacter
                var configuration = button.configuration
                configuration?.title = displayedCharacter
                button.configuration = configuration

                if let alternate = activeLayout.alternate(for: character) {
                    button.alternateCharacter = shiftState.usesUppercase ? alternate.uppercased() : alternate
                }
            }
            view.subviews.forEach(refreshButtons)
        }

        refreshButtons(in: keyboardStack)
        var configuration = shiftButton?.configuration
        configuration?.image = UIImage(systemName: shiftImageName)
        shiftButton?.configuration = configuration
    }

    @objc private func insertCharacter(_ sender: AlternateKeyButton) {
        guard let character = sender.inputCharacter else { return }
        textDocumentProxy.insertText(character)
        resetTemporaryShift()
    }

    @objc private func insertAlternateCharacter(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let button = gesture.view as? AlternateKeyButton,
              let alternate = button.alternateCharacter else { return }
        textDocumentProxy.insertText(alternate)
        resetTemporaryShift()
    }

    @objc private func insertSpace() {
        textDocumentProxy.insertText(" ")
    }

    @objc private func insertReturn() {
        textDocumentProxy.insertText("\n")
        if activePage == .letters {
            shiftState = .uppercase
            rebuildKeyboard()
        }
    }

    @objc private func startDeleting() {
        textDocumentProxy.deleteBackward()
        deleteRepeatTask?.cancel()
        deleteRepeatTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(430))
            while !Task.isCancelled {
                self?.textDocumentProxy.deleteBackward()
                try? await Task.sleep(for: .milliseconds(75))
            }
        }
    }

    @objc private func stopDeleting() {
        deleteRepeatTask?.cancel()
    }

    @objc private func toggleShift() {
        let now = CACurrentMediaTime()
        if now - previousShiftTapTime < 0.35 {
            shiftState = .capsLocked
        } else {
            shiftState = shiftState == .lowercase ? .uppercase : .lowercase
        }
        previousShiftTapTime = now
        rebuildKeyboard()
    }

    @objc private func toggleLettersAndNumbers() {
        activePage = activePage == .letters ? .numbers : .letters
        if activePage == .letters {
            shiftState = .lowercase
        }
        rebuildKeyboard()
    }

    @objc private func showNumbers() {
        activePage = .numbers
        rebuildKeyboard()
    }

    @objc private func showSymbols() {
        activePage = .symbols
        rebuildKeyboard()
    }

    private func resetTemporaryShift() {
        guard activePage == .letters, shiftState == .uppercase else { return }
        shiftState = .lowercase
        refreshLetterKeyCase()
    }

    @objc private func translateCurrentText() {
        reloadPreferencesIfNeeded()

        guard hasFullAccess else {
            showToast(copy.text(.fullAccessRequired), error: true)
            return
        }

        guard let source = textDocumentProxy.documentContextBeforeInput,
              !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            showToast(copy.text(.noText), error: true)
            return
        }

        let apiKey: String
        do {
            guard let storedKey = try SharedKeychain.readAPIKey(for: selectedProvider), !storedKey.isEmpty else {
                showToast(copy.missingKeyMessage(for: selectedProvider), error: true)
                return
            }
            apiKey = storedKey
        } catch {
            showToast(copy.storageMessage(for: error), error: true)
            return
        }

        UIPasteboard.general.string = source
        setTranslating(true)
        translationTask?.cancel()
        let provider = selectedProvider
        let sourceLanguage = activeLayout
        let destinationLanguage = targetLanguage
        translationTask = Task { [weak self, provider, sourceLanguage, destinationLanguage] in
            do {
                let translation = try await TranslationService.translate(
                    source,
                    apiKey: apiKey,
                    provider: provider,
                    from: sourceLanguage,
                    to: destinationLanguage
                )
                guard !Task.isCancelled else { return }
                self?.replaceTextIfUnchanged(source, with: translation)
            } catch {
                guard !Task.isCancelled else { return }
                self?.setTranslating(false)
                if let translationError = error as? TranslationServiceError,
                   let copy = self?.copy {
                    self?.showToast(translationError.localizedDescription(using: copy), error: true)
                } else {
                    self?.showToast(error.localizedDescription, error: true)
                }
            }
        }
    }

    private func replaceTextIfUnchanged(_ source: String, with translation: String) {
        guard textDocumentProxy.documentContextBeforeInput == source else {
            setTranslating(false)
            showToast(copy.text(.textChanged), error: true)
            return
        }

        for _ in source {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(translation)
        setTranslating(false)
    }

    private func setTranslating(_ translating: Bool) {
        translateButton.isEnabled = !translating
        var configuration = translateButton.configuration
        configuration?.image = translating ? nil : UIImage(systemName: "character.book.closed")
        translateButton.configuration = configuration

        if translating {
            translationSpinner.startAnimating()
        } else {
            translationSpinner.stopAnimating()
        }
    }

    private func showToast(_ text: String, error: Bool) {
        toastTask?.cancel()
        toastLabel.text = "  \(text)  "
        toastLabel.backgroundColor = error ? .systemRed : .secondaryLabel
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
