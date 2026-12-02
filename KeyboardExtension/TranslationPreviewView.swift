import UIKit

/// A read-only preview; never becomes the host's text input or stores content on disk.
final class TranslationPreviewView: UIView {
    private let original = UILabel()
    private let output = UITextView()
    private let cancel = UIButton(type: .system)
    private let insert = UIButton(type: .system)
    var onCancel: (() -> Void)?
    var onInsert: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .secondarySystemBackground
        layer.cornerRadius = 12
        original.font = .preferredFont(forTextStyle: .caption1)
        original.textColor = .secondaryLabel
        original.numberOfLines = 2
        output.font = .preferredFont(forTextStyle: .body)
        output.isEditable = false
        output.isSelectable = false
        output.backgroundColor = .clear
        output.textContainerInset = .zero
        cancel.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        insert.addTarget(self, action: #selector(insertTapped), for: .touchUpInside)
        let buttons = UIStackView(arrangedSubviews: [cancel, UIView(), insert])
        buttons.axis = .horizontal
        buttons.heightAnchor.constraint(equalToConstant: 36).isActive = true
        let content = UIStackView(arrangedSubviews: [original, output, buttons])
        content.axis = .vertical
        content.spacing = 6
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            content.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6)
        ])
        isHidden = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(original text: String, translation: String, copy: AppCopy) {
        original.text = "\(copy.feature(.original)): \(text)"
        output.text = translation
        output.accessibilityLabel = copy.feature(.translation)
        cancel.setTitle(copy.feature(.cancel), for: .normal)
        insert.setTitle(copy.feature(.insert), for: .normal)
        isHidden = false
    }

    func clear() { original.text = nil; output.text = nil; isHidden = true }
    @objc private func cancelTapped() { onCancel?() }
    @objc private func insertTapped() { onInsert?() }
}
