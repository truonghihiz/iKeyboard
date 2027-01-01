import UIKit

public protocol SuggestionBarDelegate: AnyObject {
    func suggestionBarDidTapMenu()
    func suggestionBarDidTapClipboard()
    func suggestionBarDidTapSoundToggle()
    func suggestionBarDidSelectSuggestion(_ suggestion: WordSuggestion)
}

/// Top bar inside the rounded typewriter keyboard tray:
/// [2x2 Grid] |  "pocke"  |  [ pocket ]  |  Locke  | [Clipboard] [Bell]
public final class SuggestionBarView: UIView {
    public weak var delegate: SuggestionBarDelegate?

    private let menuButton = UIButton(type: .system)
    private let clipboardButton = UIButton(type: .system)
    private let soundButton = UIButton(type: .system)
    private let stackView = UIStackView()
    private var slotButtons: [UIButton] = []
    private var dividers: [UIView] = []
    private var currentSuggestions: [WordSuggestion] = []
    private var palette: TypewriterPalette = .coolSilver

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        let iconConfig = UIImage.SymbolConfiguration(pointSize: 13.5, weight: .regular)

        menuButton.setImage(UIImage(systemName: "square.grid.2x2", withConfiguration: iconConfig), for: .normal)
        menuButton.addTarget(self, action: #selector(didTapMenu), for: .touchUpInside)
        menuButton.translatesAutoresizingMaskIntoConstraints = false
        addSubview(menuButton)

        clipboardButton.setImage(UIImage(systemName: "doc.on.clipboard", withConfiguration: iconConfig), for: .normal)
        clipboardButton.addTarget(self, action: #selector(didTapClipboard), for: .touchUpInside)
        clipboardButton.translatesAutoresizingMaskIntoConstraints = false
        clipboardButton.layer.cornerRadius = 7
        addSubview(clipboardButton)

        soundButton.setImage(UIImage(systemName: "bell.fill", withConfiguration: iconConfig), for: .normal)
        soundButton.addTarget(self, action: #selector(didTapSound), for: .touchUpInside)
        soundButton.translatesAutoresizingMaskIntoConstraints = false
        soundButton.layer.cornerRadius = 7
        addSubview(soundButton)

        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.distribution = .fillEqually
        stackView.spacing = 4
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)

        for i in 0..<3 {
            let btn = UIButton(type: .system)
            btn.tag = i
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 13.5, weight: .regular)
            btn.titleLabel?.lineBreakMode = .byTruncatingTail
            btn.layer.cornerRadius = 8
            btn.addTarget(self, action: #selector(didTapSuggestion(_:)), for: .touchUpInside)
            slotButtons.append(btn)
            stackView.addArrangedSubview(btn)

            if i < 2 {
                let div = UIView()
                div.translatesAutoresizingMaskIntoConstraints = false
                addSubview(div)
                dividers.append(div)
            }
        }

        // Left hairline divider next to 2x2 icon (matches Post 2)
        let leftDiv = UIView()
        leftDiv.translatesAutoresizingMaskIntoConstraints = false
        addSubview(leftDiv)
        dividers.append(leftDiv)

        NSLayoutConstraint.activate([
            menuButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            menuButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            menuButton.widthAnchor.constraint(equalToConstant: 28),
            menuButton.heightAnchor.constraint(equalToConstant: 28),

            leftDiv.leadingAnchor.constraint(equalTo: menuButton.trailingAnchor, constant: 4),
            leftDiv.centerYAnchor.constraint(equalTo: centerYAnchor),
            leftDiv.widthAnchor.constraint(equalToConstant: 0.7),
            leftDiv.heightAnchor.constraint(equalToConstant: 16),

            soundButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            soundButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            soundButton.widthAnchor.constraint(equalToConstant: 26),
            soundButton.heightAnchor.constraint(equalToConstant: 24),

            clipboardButton.trailingAnchor.constraint(equalTo: soundButton.leadingAnchor, constant: -6),
            clipboardButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            clipboardButton.widthAnchor.constraint(equalToConstant: 26),
            clipboardButton.heightAnchor.constraint(equalToConstant: 24),

            stackView.leadingAnchor.constraint(equalTo: leftDiv.trailingAnchor, constant: 6),
            stackView.trailingAnchor.constraint(equalTo: clipboardButton.leadingAnchor, constant: -6),
            stackView.topAnchor.constraint(equalTo: topAnchor, constant: 5),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -5),
        ])
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        // Position the two inner suggestion dividers cleanly between slot 0-1 and slot 1-2.
        if dividers.count >= 2, slotButtons.count == 3 {
            let y = (bounds.height - 15) / 2.0
            let f0 = stackView.convert(slotButtons[0].frame, to: self)
            let f1 = stackView.convert(slotButtons[1].frame, to: self)
            dividers[0].frame = CGRect(x: f0.maxX + 1.5, y: y, width: 0.7, height: 15)
            dividers[1].frame = CGRect(x: f1.maxX + 1.5, y: y, width: 0.7, height: 15)
        }
    }

    public func apply(palette: TypewriterPalette) {
        self.palette = palette
        menuButton.tintColor = palette.toolbarIcon
        clipboardButton.tintColor = palette.toolbarIcon
        soundButton.tintColor = palette.toolbarIcon
        clipboardButton.backgroundColor = palette.toolbarChipFill.withAlphaComponent(0.75)
        soundButton.backgroundColor = palette.toolbarChipFill.withAlphaComponent(0.75)
        for div in dividers {
            div.backgroundColor = palette.suggestionDivider
        }
        renderSuggestions()
    }

    public func updateToolbarState(soundEnabled: Bool, clipboardOpen: Bool, menuOpen: Bool) {
        let iconConfig = UIImage.SymbolConfiguration(pointSize: 13.0, weight: .regular)
        let bellName = soundEnabled ? "bell.fill" : "bell.slash"
        soundButton.setImage(UIImage(systemName: bellName, withConfiguration: iconConfig), for: .normal)
        clipboardButton.backgroundColor = clipboardOpen
            ? palette.suggestionActivePill
            : palette.toolbarChipFill.withAlphaComponent(0.75)
        clipboardButton.tintColor = clipboardOpen ? palette.panelAccent : palette.toolbarIcon
        menuButton.tintColor = menuOpen ? palette.panelAccent : palette.toolbarIcon
    }

    public func setSuggestions(_ items: [WordSuggestion], visible: Bool) {
        currentSuggestions = visible ? items : []
        renderSuggestions()
    }

    private func renderSuggestions() {
        for (i, btn) in slotButtons.enumerated() {
            if i < currentSuggestions.count, !currentSuggestions[i].displayTitle.isEmpty {
                let item = currentSuggestions[i]
                btn.isHidden = false
                btn.setTitle(item.displayTitle, for: .normal)
                btn.titleLabel?.font = UIFont.systemFont(ofSize: 13.5, weight: item.isPrimary ? .semibold : .regular)
                btn.setTitleColor(item.isPrimary ? palette.suggestionActiveText : palette.suggestionText, for: .normal)
                btn.backgroundColor = item.isPrimary ? palette.suggestionActivePill : .clear
            } else {
                btn.setTitle("", for: .normal)
                btn.backgroundColor = .clear
            }
        }
    }

    @objc private func didTapMenu() { delegate?.suggestionBarDidTapMenu() }
    @objc private func didTapClipboard() { delegate?.suggestionBarDidTapClipboard() }
    @objc private func didTapSound() { delegate?.suggestionBarDidTapSoundToggle() }

    @objc private func didTapSuggestion(_ sender: UIButton) {
        let idx = sender.tag
        guard idx < currentSuggestions.count, !currentSuggestions[idx].replacementWord.isEmpty else { return }
        delegate?.suggestionBarDidSelectSuggestion(currentSuggestions[idx])
    }
}
