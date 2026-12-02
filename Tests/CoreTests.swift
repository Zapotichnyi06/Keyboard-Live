import XCTest
import Security
@testable import KeyboardLiveCore

final class DocumentEditingTests: XCTestCase {
    let field = UUID()
    func snapshot(_ before: String?, _ selected: String? = nil, _ after: String? = "", id: UUID? = nil) -> DocumentSnapshot {
        DocumentSnapshot(identifier: id ?? field, before: before, selected: selected, after: after)
    }

    func testSelectionTakesPriorityAndCannotReplaceOtherFieldOrSelection() {
        let source = snapshot("before ", "hello", " after")
        XCTAssertEqual(source.source, "hello")
        XCTAssertTrue(source.canReplace(in: source))
        XCTAssertFalse(source.canReplace(in: snapshot("before ", "hello", " after", id: UUID())))
        XCTAssertFalse(source.canReplace(in: snapshot("before ", "changed", " after")))
        XCTAssertFalse(source.canReplace(in: snapshot("before ", "hello", " changed")))
    }

    func testOnlyCurrentParagraphAndUnknownContextIsNotEditable() {
        XCTAssertEqual(snapshot("Older paragraph\nHi 👨‍👩‍👧‍👦!").source, "Hi 👨‍👩‍👧‍👦!")
        XCTAssertFalse(snapshot(nil).canReplace(in: snapshot(nil)))
        XCTAssertFalse(snapshot("\n ").canReplace(in: snapshot("\n ")))
    }

    func testUndoRequiresExactPostTranslationContext() {
        let applied = snapshot("Earlier\nSalut 👋", nil, " later")
        let undo = TranslationUndo(original: "Hi 👋", translation: "Salut 👋", appliedSnapshot: applied)
        XCTAssertTrue(undo.canRestore(in: applied))
        XCTAssertFalse(undo.canRestore(in: snapshot("Earlier\nSalut 👋!", nil, " later")))
        XCTAssertFalse(undo.canRestore(in: snapshot("Earlier\nSalut 👋", nil, "changed")))
        XCTAssertFalse(undo.canRestore(in: snapshot("Earlier\nSalut 👋", nil, " later", id: UUID())))
        XCTAssertFalse(undo.canRestore(in: snapshot("Earlier\nSalut 👋", "x", " later")))
    }

    func testDoubleSpaceDoesNotAlterWhitespacePunctuationOrSlowTyping() {
        XCTAssertTrue(KeyboardTyping.shouldInsertPeriod(before: "Hello ", elapsed: 0.1, enabled: true))
        for before in [" ", "Hello! ", "Hello  ", "\n "] {
            XCTAssertFalse(KeyboardTyping.shouldInsertPeriod(before: before, elapsed: 0.1, enabled: true))
        }
        XCTAssertFalse(KeyboardTyping.shouldInsertPeriod(before: "Hello ", elapsed: 1, enabled: true))
        XCTAssertFalse(KeyboardTyping.shouldInsertPeriod(before: "Hello ", elapsed: 0.1, enabled: false))
    }

    func testHostWordCapitalizationAtWordBoundaries() {
        XCTAssertTrue(KeyboardTyping.shouldCapitalize("", enabled: true, mode: .words))
        XCTAssertTrue(KeyboardTyping.shouldCapitalize("New ", enabled: true, mode: .words))
        XCTAssertFalse(KeyboardTyping.shouldCapitalize("New Y", enabled: true, mode: .words))
        XCTAssertFalse(KeyboardTyping.shouldCapitalize(nil, enabled: true, mode: .words))
    }

    func testHostAllCharacterModeAndUserOptOut() {
        XCTAssertTrue(KeyboardTyping.shouldCapitalize("ab", enabled: true, mode: .allCharacters))
        XCTAssertTrue(KeyboardTyping.shouldCapitalize(nil, enabled: true, mode: .allCharacters))
        XCTAssertFalse(KeyboardTyping.shouldCapitalize("", enabled: false, mode: .allCharacters))
        XCTAssertFalse(KeyboardTyping.shouldCapitalize("", enabled: true, mode: .none))
    }

    func testSentenceModeRecognizesLineEndingsAndClosingQuotes() {
        for before in ["Line\r", "Line\r\n", "Line\u{2028}", "Hello!\" ", "Bonjour! » "] {
            XCTAssertTrue(KeyboardTyping.shouldCapitalize(before, enabled: true), before)
        }
        XCTAssertFalse(KeyboardTyping.shouldCapitalize("A \"word\" ", enabled: true))
    }

    func testCapitalizationAndAccentChoices() {
        XCTAssertTrue(KeyboardTyping.shouldCapitalize("Hi! ", enabled: true))
        XCTAssertTrue(KeyboardTyping.shouldCapitalize("", enabled: true))
        XCTAssertFalse(KeyboardTyping.shouldCapitalize("Hi ", enabled: true))
        XCTAssertFalse(KeyboardTyping.shouldCapitalize(nil, enabled: true))
        XCTAssertFalse(KeyboardTyping.shouldCapitalize("", enabled: false))
        XCTAssertEqual(SupportedLanguage.french.alternates(for: "E"), ["é", "è", "ê", "ë"])
        XCTAssertEqual(SupportedLanguage.ukrainian.alternates(for: "г"), ["ґ"])
    }
}

final class SettingsAndCredentialTests: XCTestCase {
    func testProviderModelsAreIndependentAndBlankFallsBack() {
        let name = "KeyboardLiveTests.\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SettingsStore(defaults: defaults)
        store.setModel(" custom-model ", for: .groq)
        XCTAssertEqual(store.model(for: .groq), "custom-model")
        XCTAssertEqual(store.model(for: .openAI), AIProvider.openAI.defaultModel)
        store.setModel(" ", for: .groq)
        XCTAssertEqual(store.model(for: .groq), AIProvider.groq.defaultModel)
        XCTAssertTrue(store.bool("preview", default: true))
        store.set(false, for: "preview")
        XCTAssertFalse(store.bool("preview", default: true))
    }

    func testLegacyLanguagePairMigrationAndInvalidValues() {
        let name = "KeyboardLiveTests.\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set("english", forKey: "keyboardLanguage")
        defaults.set("french", forKey: "targetLanguage")
        let store = SettingsStore(defaults: defaults)
        XCTAssertEqual(store.languages.source, .english)
        XCTAssertEqual(store.languages.target, .french)
        store.saveLanguages(keyboard: .ukrainian, target: .ukrainian)
        XCTAssertEqual(store.snapshot.keyboardLanguage, .ukrainian)
        XCTAssertEqual(store.snapshot.targetLanguage, .french)
        XCTAssertEqual(defaults.string(forKey: "keyboardLanguage"), "english")
        defaults.set("unknown-provider", forKey: "provider")
        XCTAssertEqual(store.provider, .groq)
        defaults.set("unknown-style", forKey: "translationStyle")
        XCTAssertEqual(store.style, .casual)
        defaults.set(["source": "unknown", "target": "unknown"], forKey: "languagePair")
        XCTAssertEqual(store.languages.source, .russian)
        XCTAssertEqual(store.languages.target, .french)
    }

    func testAllFeatureStringsExistInAllLanguages() {
        for language in SupportedLanguage.allCases {
            for key in FeatureKey.allCases { XCTAssertFalse(AppCopy(language: language).feature(key).isEmpty) }
            for key in InterfaceKey.allCases { XCTAssertFalse(AppCopy(language: language).ui(key).isEmpty) }
        }
    }

    func testKeyUpdateFailureNeverFallsBackToDestructiveReplacement() {
        let writer = FakeWriter(updates: [errSecInteractionNotAllowed])
        XCTAssertThrowsError(try KeychainWrite.save(Data("new".utf8), query: [:], writer: writer))
        XCTAssertEqual(writer.addCount, 0)
    }

    func testKeyUpdateAndAddRace() throws {
        let writer = FakeWriter(updates: [errSecItemNotFound, errSecSuccess], addStatus: errSecDuplicateItem)
        try KeychainWrite.save(Data("new".utf8), query: [:], writer: writer)
        XCTAssertEqual(writer.addCount, 1)
        XCTAssertEqual(writer.updateCount, 2)
    }
}

private final class FakeWriter: KeychainWriting {
    var updates: [OSStatus]
    let addStatus: OSStatus
    var addCount = 0
    var updateCount = 0
    init(updates: [OSStatus], addStatus: OSStatus = errSecSuccess) { self.updates = updates; self.addStatus = addStatus }
    func update(_ query: [CFString: Any], attributes: [CFString: Any]) -> OSStatus {
        updateCount += 1
        return updates.removeFirst()
    }
    func add(_ query: [CFString: Any]) -> OSStatus { addCount += 1; return addStatus }
}

@MainActor
final class DocumentEditorTests: XCTestCase {
    func testReplaceAndRestoreSelectionKeepBothSidesAndEmoji() async throws {
        let document = MemoryDocument(before: "Before ", selection: "Hi 👨‍👩‍👧‍👦", after: " after")
        let editor = DocumentEditor(document: document)
        let undo = try XCTUnwrap(editor.apply("Salut 👋", to: document.snapshot))
        XCTAssertEqual(document.before, "Before Salut 👋")
        XCTAssertEqual(document.after, " after")
        try editor.restore(undo)
        XCTAssertEqual(document.before, "Before Hi 👨‍👩‍👧‍👦")
        XCTAssertEqual(document.after, " after")
    }

    func testParagraphEditDoesNotDeleteEarlierParagraphOrTextAfterCursor() async throws {
        let document = MemoryDocument(before: "Keep this\nHi 👋", after: " suffix")
        let undo = try DocumentEditor(document: document).apply("Salut", to: document.snapshot)
        XCTAssertNotNil(undo)
        XCTAssertEqual(document.before, "Keep this\nSalut")
        XCTAssertEqual(document.after, " suffix")
    }

    func testStaleApplyAndUndoPerformNoEdits() async throws {
        let document = MemoryDocument(before: "Hi")
        let stale = document.snapshot
        document.before += "!"
        let editor = DocumentEditor(document: document)
        XCTAssertThrowsError(try editor.apply("Salut", to: stale))
        XCTAssertEqual(document.mutations, 0)
        let undo = try XCTUnwrap(editor.apply("Salut", to: document.snapshot))
        document.before += "!"
        let mutations = document.mutations
        XCTAssertThrowsError(try editor.restore(undo))
        XCTAssertEqual(document.mutations, mutations)
        XCTAssertEqual(document.before, "Salut!")
    }
}

@MainActor
private final class MemoryDocument: EditableDocument {
    let id = UUID()
    var before: String
    var selection: String?
    var after: String
    var mutations = 0
    init(before: String, selection: String? = nil, after: String = "") {
        self.before = before; self.selection = selection; self.after = after
    }
    var snapshot: DocumentSnapshot {
        DocumentSnapshot(identifier: id, before: before, selected: selection, after: after)
    }
    func deleteBackward() {
        mutations += 1
        if selection != nil { selection = nil }
        else if !before.isEmpty { before.removeLast() }
    }
    func insertText(_ text: String) {
        mutations += 1
        selection = nil
        before += text
    }
}
