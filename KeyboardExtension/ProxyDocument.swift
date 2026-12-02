import UIKit

@MainActor
struct ProxyDocument: EditableDocument {
    let proxy: UITextDocumentProxy
    var snapshot: DocumentSnapshot {
        DocumentSnapshot(identifier: proxy.documentIdentifier, before: proxy.documentContextBeforeInput,
                         selected: proxy.selectedText, after: proxy.documentContextAfterInput)
    }
    func deleteBackward() { proxy.deleteBackward() }
    func insertText(_ text: String) { proxy.insertText(text) }
}
