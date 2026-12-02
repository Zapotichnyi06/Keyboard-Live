import Foundation

/// A point-in-time view of only the context exposed by the host app.
struct DocumentSnapshot: Equatable {
    let identifier: UUID
    let before: String?
    let selected: String?
    let after: String?

    var source: String? {
        if let selected, !selected.isEmpty { return selected }
        guard let before else { return nil }
        // Never translate preceding paragraphs or try to read beyond iOS's context window.
        return before.components(separatedBy: .newlines).last
    }

    var replacesSelection: Bool { !(selected ?? "").isEmpty }

    func canReplace(in current: DocumentSnapshot) -> Bool {
        self == current && !(source ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct TranslationUndo {
    let original: String
    let translation: String
    let appliedSnapshot: DocumentSnapshot

    func canRestore(in current: DocumentSnapshot) -> Bool {
        appliedSnapshot == current && !current.replacesSelection &&
            current.before?.hasSuffix(translation) == true
    }
}

@MainActor
protocol EditableDocument {
    var snapshot: DocumentSnapshot { get }
    func deleteBackward()
    func insertText(_ text: String)
}

enum DocumentEditError: Error { case changed }

/// Owns the actual edit sequence as well as its preconditions.
@MainActor
struct DocumentEditor {
    let document: EditableDocument

    func apply(_ translation: String, to original: DocumentSnapshot) throws -> TranslationUndo? {
        guard original.canReplace(in: document.snapshot), let source = original.source else {
            throw DocumentEditError.changed
        }
        if !original.replacesSelection {
            for _ in source { document.deleteBackward() }
        }
        document.insertText(translation)
        let applied = document.snapshot
        let undo = TranslationUndo(original: source, translation: translation, appliedSnapshot: applied)
        return undo.canRestore(in: applied) ? undo : nil
    }

    func restore(_ undo: TranslationUndo) throws {
        guard undo.canRestore(in: document.snapshot) else { throw DocumentEditError.changed }
        for _ in undo.translation { document.deleteBackward() }
        document.insertText(undo.original)
    }
}

enum KeyboardCapitalizationMode {
    case none, words, sentences, allCharacters
}

enum KeyboardTyping {
    static func shouldCapitalize(_ before: String?, enabled: Bool,
                                 mode: KeyboardCapitalizationMode = .sentences) -> Bool {
        guard enabled, mode != .none else { return false }
        if mode == .allCharacters { return true }
        guard let before else { return false }
        if before.isEmpty { return true }
        if mode == .words { return before.last?.isWhitespace == true }
        if before.last?.isNewline == true { return true }
        guard before.last?.isWhitespace == true else { return false }
        var trimmed = before.trimmingCharacters(in: .whitespacesAndNewlines)
        // A sentence can end inside quotes or brackets: Hello!" <space>
        while let last = trimmed.last, "\"'’”»)]}".contains(last) {
            trimmed.removeLast()
            trimmed = trimmed.trimmingCharacters(in: .whitespaces)
        }
        return trimmed.isEmpty || trimmed.last.map { ".!?…".contains($0) } == true
    }

    static func shouldInsertPeriod(before: String?, elapsed: TimeInterval?, enabled: Bool) -> Bool {
        guard enabled, let elapsed, elapsed >= 0, elapsed < 0.35,
              let before, before.hasSuffix(" "), before.count >= 2 else { return false }
        let preceding = before.dropLast().last!
        return preceding.isLetter || preceding.isNumber
    }
}
