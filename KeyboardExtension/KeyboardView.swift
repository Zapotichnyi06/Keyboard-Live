import UIKit

final class AlternateKeyButton: UIButton {
    var inputCharacter: String?
    var alternateCharacter: String?

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -3, dy: -4).contains(point)
    }
}

extension KeyboardViewController {
    func configureInterface() {
        view.backgroundColor = keyboardBackgroundColor
        view.tintColor = .white
        previewView.tintColor = .label

        keyboardStack.axis = .vertical
        keyboardStack.spacing = 9
        keyboardStack.isLayoutMarginsRelativeArrangement = true
        keyboardStack.layoutMargins = UIEdgeInsets(top: 10, left: 6, bottom: 10, right: 6)
        keyboardStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keyboardStack)

        keyboardTopConstraint = keyboardStack.topAnchor.constraint(equalTo: view.topAnchor)
        NSLayoutConstraint.activate([
            keyboardStack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keyboardStack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keyboardTopConstraint,
            keyboardStack.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        heightConstraint = view.heightAnchor.constraint(equalToConstant: 266)
        heightConstraint.priority = .init(999)
        heightConstraint.isActive = true

        configureTranslationButton()
        configureLanguageButton()
        configureToast()
        previewView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(previewView)
        NSLayoutConstraint.activate([
            previewView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            previewView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
            previewView.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            previewView.heightAnchor.constraint(equalToConstant: 172)
        ])
        previewView.onCancel = { [weak self] in self?.cancelTranslation() }
        previewView.onInsert = { [weak self] in self?.applyPreview() }
        cancelButton.addTarget(self, action: #selector(cancelTranslationTapped), for: .touchUpInside)
        undoButton.addTarget(self, action: #selector(restoreOriginal), for: .touchUpInside)
    }

    func configureTranslationButton() {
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

    func configureLanguageButton() {
        applyKeyStyle(to: languageButton, role: .functional)
        languageButton.widthAnchor.constraint(equalToConstant: 68).isActive = true
        languageButton.showsMenuAsPrimaryAction = true
        languageButton.menu = UIMenu(children: [UIDeferredMenuElement.uncached { [weak self] completion in
            guard let self else {
                completion([])
                return
            }
            self.reloadPreferencesIfNeeded()
            completion(self.makeLanguageMenus())
        }])
        updateLanguageButton()
    }

    func configureToast() {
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

    func rebuildKeyboard() {
        stopDeleting()
        keyboardStack.arrangedSubviews.forEach {
            keyboardStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        keyboardStack.addArrangedSubview(makeActionBar())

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

    func addLetterRows() {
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

    func addNumberRows() {
        keyboardStack.addArrangedSubview(makeCharacterRow(Array("1234567890").map(String.init), inset: 0))
        keyboardStack.addArrangedSubview(makeCharacterRow(["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""], inset: 0))
        keyboardStack.addArrangedSubview(makeSideActionRow(
            leadingButton: makeModeButton(title: "#+=", action: #selector(showSymbols)),
            characters: [".", ",", "?", "!", "'"],
            trailingButton: makeDeleteButton()
        ))
    }

    func addSymbolRows() {
        keyboardStack.addArrangedSubview(makeCharacterRow(["[", "]", "{", "}", "#", "%", "^", "*", "+", "="], inset: 0))
        keyboardStack.addArrangedSubview(makeCharacterRow(["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"], inset: 0))
        keyboardStack.addArrangedSubview(makeSideActionRow(
            leadingButton: makeModeButton(title: "123", action: #selector(showNumbers)),
            characters: [".", ",", "?", "!", "'"],
            trailingButton: makeDeleteButton()
        ))
    }

    func makeCharacterRow(_ characters: [String], inset: CGFloat) -> UIStackView {
        let row = makeHorizontalStack()
        row.distribution = .fillEqually
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: inset, bottom: 0, trailing: inset)

        characters.forEach { row.addArrangedSubview(makeCharacterButton($0)) }
        return row
    }

    func makeLetterRow(_ characters: [String]) -> (container: UIView, buttons: [AlternateKeyButton]) {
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

    func makeLetterActionRow(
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

    func makeSideActionRow(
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

    func makeBottomRow() -> UIStackView {
        let row = makeHorizontalStack()

        let pageTitle = activePage == .letters ? "123" : "ABC"
        let pageButton = makeModeButton(title: pageTitle, action: #selector(toggleLettersAndNumbers))
        pageButton.widthAnchor.constraint(equalToConstant: 49).isActive = true
        row.addArrangedSubview(pageButton)
        if needsInputModeSwitchKey {
            let globe = makeFunctionalButton(image: UIImage(systemName: "globe"))
            globe.accessibilityLabel = "Next keyboard"
            globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            globe.widthAnchor.constraint(equalToConstant: 30).isActive = true
            row.addArrangedSubview(globe)
        }

        translateButton.removeFromSuperview()
        row.addArrangedSubview(translateButton)

        languageButton.removeFromSuperview()
        row.addArrangedSubview(languageButton)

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

    func makeHorizontalStack() -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = keySpacing
        stack.distribution = .fill
        return stack
    }

    func makeCharacterButton(_ character: String) -> AlternateKeyButton {
        let button = AlternateKeyButton(type: .system)
        let displayedCharacter = displayCharacter(character)
        button.inputCharacter = displayedCharacter
        applyKeyStyle(to: button, title: displayedCharacter, role: .character)
        button.addTarget(self, action: #selector(insertCharacter(_:)), for: .touchUpInside)

        if activePage == .letters {
            let alternatives = activeLayout.alternates(for: character)
            if !alternatives.isEmpty {
                button.menu = UIMenu(children: alternatives.map { alternate in
                    let value = shiftState.usesUppercase ? alternate.uppercased() : alternate
                    return UIAction(title: value) { [weak self] _ in
                        guard let self else { return }
                        self.prepareForTyping()
                        self.textDocumentProxy.insertText(value)
                        self.resetTemporaryShift()
                        self.synchronizeCapitalization()
                    }
                })
            }
        }

        return button
    }

    func makeShiftButton() -> UIButton {
        let button = makeFunctionalButton(image: UIImage(systemName: shiftImageName))
        button.accessibilityLabel = copy.text(.shiftAccessibility)
        button.addTarget(self, action: #selector(toggleShift), for: .touchUpInside)
        shiftButton = button
        return button
    }

    func makeDeleteButton() -> UIButton {
        let button = makeFunctionalButton(image: UIImage(systemName: "delete.left"))
        button.accessibilityLabel = copy.text(.deleteAccessibility)
        button.addTarget(self, action: #selector(startDeleting), for: .touchDown)
        button.addTarget(self, action: #selector(stopDeleting), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        return button
    }

    func makeModeButton(title: String, action: Selector) -> UIButton {
        let button = makeFunctionalButton(title: title)
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    func makeFunctionalButton(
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

    enum KeyRole {
        case character
        case functional
        case returnKey
        case translation
    }

    func applyKeyStyle(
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

    var keyboardBackgroundColor: UIColor {
        UIColor(white: 0.08, alpha: 1)
    }

    func backgroundColor(for _: KeyRole) -> UIColor {
        UIColor(white: 0.24, alpha: 1)
    }

    func highlightedBackgroundColor(for _: KeyRole) -> UIColor {
        UIColor(white: 0.35, alpha: 1)
    }

    func displayCharacter(_ character: String) -> String {
        guard activePage == .letters, shiftState.usesUppercase else {
            return character
        }
        return character.uppercased()
    }

    var shiftImageName: String {
        switch shiftState {
        case .lowercase: return "shift"
        case .uppercase: return "shift.fill"
        case .capsLocked: return "capslock.fill"
        }
    }

    func refreshLetterKeyCase() {
        func refreshButtons(in view: UIView) {
            if let button = view as? AlternateKeyButton,
               let inputCharacter = button.inputCharacter {
                let character = inputCharacter.lowercased()
                let displayedCharacter = displayCharacter(character)
                button.inputCharacter = displayedCharacter
                var configuration = button.configuration
                configuration?.title = displayedCharacter
                button.configuration = configuration

                let alternatives = activeLayout.alternates(for: character)
                button.menu = alternatives.isEmpty ? nil : UIMenu(children: alternatives.map { alternate in
                    let value = shiftState.usesUppercase ? alternate.uppercased() : alternate
                    return UIAction(title: value) { [weak self] _ in
                        guard let self else { return }
                        self.prepareForTyping()
                        self.textDocumentProxy.insertText(value)
                        self.resetTemporaryShift()
                        self.synchronizeCapitalization()
                    }
                })
            }
            view.subviews.forEach(refreshButtons)
        }

        refreshButtons(in: keyboardStack)
        var configuration = shiftButton?.configuration
        configuration?.image = UIImage(systemName: shiftImageName)
        shiftButton?.configuration = configuration
    }

    func makeActionBar() -> UIStackView {
        let row = makeHorizontalStack()
        row.heightAnchor.constraint(equalToConstant: 28).isActive = true
        let label = UILabel()
        label.text = selectedProvider.displayName
        label.textColor = .secondaryLabel
        label.font = .systemFont(ofSize: 11)
        cancelButton.removeFromSuperview()
        undoButton.removeFromSuperview()
        [cancelButton, undoButton].forEach { $0.titleLabel?.font = .systemFont(ofSize: 12, weight: .medium) }
        row.addArrangedSubview(label)
        row.addArrangedSubview(UIView())
        row.addArrangedSubview(cancelButton)
        row.addArrangedSubview(undoButton)
        updateActions()
        return row
    }

}
