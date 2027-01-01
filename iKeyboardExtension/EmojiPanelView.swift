import UIKit

public protocol EmojiPanelDelegate: AnyObject {
    func emojiPanelDidSelect(_ emoji: String)
    func emojiPanelDidTapBackspace()
    func emojiPanelDidTapClose()
}

public final class EmojiPanelView: UIView {
    public weak var delegate: EmojiPanelDelegate?

    private let gridStack = UIStackView()
    private let footerStack = UIStackView()
    private let abcKey = TypewriterKeyView(spec: KeySpec(id: "emoji-abc", label: "ABC", kind: .modeLetters, weight: 1.4, isPill: true))
    private let deleteKey = TypewriterKeyView(spec: KeySpec(id: "emoji-del", label: "⌫", kind: .backspace, weight: 1.5, isPill: true))

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        gridStack.axis = .vertical
        gridStack.distribution = .fillEqually
        gridStack.spacing = 4
        gridStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(gridStack)

        let emojis = KeyLayout.quickEmojis
        let perRow = 8
        for rowIdx in 0..<4 {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 2
            let start = rowIdx * perRow
            let end = min(start + perRow, emojis.count)
            for idx in start..<end {
                let emoji = emojis[idx]
                let btn = UIButton(type: .system)
                btn.setTitle(emoji, for: .normal)
                btn.titleLabel?.font = UIFont.systemFont(ofSize: 24)
                btn.tag = idx
                btn.addTarget(self, action: #selector(emojiTapped(_:)), for: .touchUpInside)
                row.addArrangedSubview(btn)
            }
            gridStack.addArrangedSubview(row)
        }

        footerStack.axis = .horizontal
        footerStack.spacing = 8
        footerStack.alignment = .fill
        footerStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(footerStack)

        abcKey.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        deleteKey.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)

        let spacer = UIView()
        footerStack.addArrangedSubview(abcKey)
        footerStack.addArrangedSubview(spacer)
        footerStack.addArrangedSubview(deleteKey)

        NSLayoutConstraint.activate([
            gridStack.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            gridStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            gridStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            gridStack.bottomAnchor.constraint(equalTo: footerStack.topAnchor, constant: -6),

            footerStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            footerStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            footerStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            footerStack.heightAnchor.constraint(equalToConstant: 44),

            abcKey.widthAnchor.constraint(equalToConstant: 66),
            deleteKey.widthAnchor.constraint(equalToConstant: 66),
        ])
    }

    public func apply(palette: TypewriterPalette) {
        abcKey.apply(palette: palette)
        deleteKey.apply(palette: palette)
    }

    @objc private func emojiTapped(_ sender: UIButton) {
        guard sender.tag < KeyLayout.quickEmojis.count else { return }
        delegate?.emojiPanelDidSelect(KeyLayout.quickEmojis[sender.tag])
    }

    @objc private func deleteTapped() { delegate?.emojiPanelDidTapBackspace() }
    @objc private func closeTapped() { delegate?.emojiPanelDidTapClose() }
}
