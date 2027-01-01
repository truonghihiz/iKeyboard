import UIKit

public protocol QuickMenuDelegate: AnyObject {
    func quickMenuDidTapClipboard()
    func quickMenuDidToggleNumpad()
    func quickMenuDidToggleTelex()
    func quickMenuDidToggleTheme()
    func quickMenuDidClose()
}

/// Tactile 2x2 quick action panel opened from the top-left grid icon in the Suggestion Bar.
public final class QuickMenuView: UIView {
    public weak var delegate: QuickMenuDelegate?

    private let vStack = UIStackView()
    private let clipboardCard = QuickTileButton(icon: "doc.on.clipboard.fill", title: "Clipboard (Win+V)", subtitle: "Dán nhiều mục")
    private let numpadCard = QuickTileButton(icon: "number.circle.fill", title: "Numpad 3×4", subtitle: "Kiểu máy đánh chữ")
    private let telexCard = QuickTileButton(icon: "character.textbox", title: "Tiếng Việt Telex", subtitle: "Đang tắt")
    private let themeCard = QuickTileButton(icon: "circle.lefthalf.filled", title: "Giao diện", subtitle: "Classic Silver")
    private let closeButton = UIButton(type: .system)

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        vStack.axis = .vertical
        vStack.spacing = 8
        vStack.distribution = .fillEqually
        vStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(vStack)

        let row1 = UIStackView(arrangedSubviews: [clipboardCard, numpadCard])
        row1.axis = .horizontal
        row1.spacing = 8
        row1.distribution = .fillEqually

        let row2 = UIStackView(arrangedSubviews: [telexCard, themeCard])
        row2.axis = .horizontal
        row2.spacing = 8
        row2.distribution = .fillEqually

        vStack.addArrangedSubview(row1)
        vStack.addArrangedSubview(row2)

        clipboardCard.addTarget(self, action: #selector(clipboardTapped), for: .touchUpInside)
        numpadCard.addTarget(self, action: #selector(numpadTapped), for: .touchUpInside)
        telexCard.addTarget(self, action: #selector(telexTapped), for: .touchUpInside)
        themeCard.addTarget(self, action: #selector(themeTapped), for: .touchUpInside)

        closeButton.setTitle("Quay lại bàn phím", for: .normal)
        closeButton.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        closeButton.layer.cornerRadius = 15
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        addSubview(closeButton)

        NSLayoutConstraint.activate([
            vStack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            vStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            vStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            vStack.bottomAnchor.constraint(equalTo: closeButton.topAnchor, constant: -10),

            closeButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24),
            closeButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -24),
            closeButton.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            closeButton.heightAnchor.constraint(equalToConstant: 32),
        ])
    }

    public func refresh(palette: TypewriterPalette, isNumpad: Bool, telexEnabled: Bool, themeStyle: KeyboardThemeStyle, clipboardCount: Int) {
        clipboardCard.update(
            subtitle: clipboardCount == 0 ? "Chưa có mục nào" : "\(clipboardCount) mục đã lưu",
            isActive: clipboardCount > 0,
            palette: palette
        )
        numpadCard.update(
            subtitle: isNumpad ? "Đang bật Numpad" : "Chuyển sang số 3×4",
            isActive: isNumpad,
            palette: palette
        )
        telexCard.update(
            subtitle: telexEnabled ? "Đang bật (VI)" : "Đang tắt (EN)",
            isActive: telexEnabled,
            palette: palette
        )
        themeCard.update(
            subtitle: themeStyle == .darkmatter ? "Darkmatter" : "Classic Silver",
            isActive: themeStyle == .darkmatter,
            palette: palette
        )

        closeButton.backgroundColor = palette.panelCardFill
        closeButton.setTitleColor(palette.panelPrimaryText, for: .normal)
        closeButton.layer.borderWidth = 0.8
        closeButton.layer.borderColor = palette.panelCardBorder.cgColor
    }

    @objc private func clipboardTapped() { delegate?.quickMenuDidTapClipboard() }
    @objc private func numpadTapped() { delegate?.quickMenuDidToggleNumpad() }
    @objc private func telexTapped() { delegate?.quickMenuDidToggleTelex() }
    @objc private func themeTapped() { delegate?.quickMenuDidToggleTheme() }
    @objc private func closeTapped() { delegate?.quickMenuDidClose() }
}

private final class QuickTileButton: UIControl {
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()

    init(icon: String, title: String, subtitle: String) {
        super.init(frame: .zero)
        layer.cornerRadius = 12
        layer.borderWidth = 0.9

        iconView.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .medium))
        iconView.contentMode = .scaleAspectFit
        iconView.isUserInteractionEnabled = false
        iconView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(iconView)

        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .semibold)
        titleLabel.isUserInteractionEnabled = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)

        subtitleLabel.text = subtitle
        subtitleLabel.font = UIFont.systemFont(ofSize: 11.0, weight: .regular)
        subtitleLabel.isUserInteractionEnabled = false
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(subtitleLabel)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 22),
            iconView.heightAnchor.constraint(equalToConstant: 22),

            titleLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 8),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            titleLabel.bottomAnchor.constraint(equalTo: centerYAnchor, constant: 0),

            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: centerYAnchor, constant: 2),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet {
            alpha = isHighlighted ? 0.72 : 1.0
        }
    }

    func update(subtitle: String, isActive: Bool, palette: TypewriterPalette) {
        subtitleLabel.text = subtitle
        backgroundColor = palette.panelCardFill
        layer.borderColor = isActive ? palette.panelAccent.cgColor : palette.panelCardBorder.cgColor
        iconView.tintColor = isActive ? palette.panelAccent : palette.toolbarIcon
        titleLabel.textColor = palette.panelPrimaryText
        subtitleLabel.textColor = isActive ? palette.panelAccent : palette.panelSecondaryText
    }
}
