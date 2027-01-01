import UIKit

public protocol ClipboardPanelDelegate: AnyObject {
    func clipboardPanelDidRequestPaste(_ text: String)
    func clipboardPanelDidTapCapture()
    func clipboardPanelDidTapClose()
    func clipboardPanelDidMutateHistory()
}

/// Multi-item Clipboard History panel (Windows Win+V style) styled in iKeyboard's typewriter aesthetic.
/// Supports capturing multiple copied snippets, pinning favorites, deleting items, and tapping multiple items
/// sequentially to paste without closing the panel.
public final class ClipboardPanelView: UIView, UITableViewDataSource, UITableViewDelegate {
    public weak var delegate: ClipboardPanelDelegate?

    private let headerStack = UIStackView()
    private let captureButton = UIButton(type: .system)
    private let clearButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)
    private let statusBanner = UILabel()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let emptyLabel = UILabel()

    private var items: [ClipboardItem] = []
    private var palette: TypewriterPalette = .coolSilver
    private var hasFullAccess: Bool = true

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        backgroundColor = .clear

        headerStack.axis = .horizontal
        headerStack.spacing = 6
        headerStack.alignment = .center
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(headerStack)

        captureButton.setTitle("+ Lưu clipboard", for: .normal)
        captureButton.titleLabel?.font = UIFont.systemFont(ofSize: 12.5, weight: .semibold)
        captureButton.layer.cornerRadius = 14
        captureButton.contentEdgeInsets = UIEdgeInsets(top: 5, left: 10, bottom: 5, right: 10)
        captureButton.addTarget(self, action: #selector(didTapCapture), for: .touchUpInside)

        clearButton.setTitle("Xóa tạm", for: .normal)
        clearButton.titleLabel?.font = UIFont.systemFont(ofSize: 12.0, weight: .medium)
        clearButton.layer.cornerRadius = 14
        clearButton.contentEdgeInsets = UIEdgeInsets(top: 5, left: 9, bottom: 5, right: 9)
        clearButton.addTarget(self, action: #selector(didTapClearUnpinned), for: .touchUpInside)

        closeButton.setTitle("ABC", for: .normal)
        closeButton.titleLabel?.font = UIFont.systemFont(ofSize: 12.5, weight: .semibold)
        closeButton.layer.cornerRadius = 14
        closeButton.contentEdgeInsets = UIEdgeInsets(top: 5, left: 12, bottom: 5, right: 12)
        closeButton.addTarget(self, action: #selector(didTapClose), for: .touchUpInside)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        headerStack.addArrangedSubview(captureButton)
        headerStack.addArrangedSubview(clearButton)
        headerStack.addArrangedSubview(spacer)
        headerStack.addArrangedSubview(closeButton)

        statusBanner.font = UIFont.systemFont(ofSize: 11.0, weight: .medium)
        statusBanner.textAlignment = .center
        statusBanner.numberOfLines = 1
        statusBanner.isHidden = true
        statusBanner.translatesAutoresizingMaskIntoConstraints = false
        addSubview(statusBanner)

        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = true
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(ClipboardItemCell.self, forCellReuseIdentifier: ClipboardItemCell.reuseID)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(tableView)

        emptyLabel.text = "Chưa có mục nào được lưu.\nSao chép văn bản rồi nhấn \"+ Lưu clipboard\" để tích lũy và dán nhiều mục như Win + V."
        emptyLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .regular)
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(emptyLabel)

        NSLayoutConstraint.activate([
            headerStack.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            headerStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            headerStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            headerStack.heightAnchor.constraint(equalToConstant: 30),

            statusBanner.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 2),
            statusBanner.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            statusBanner.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),

            tableView.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 6),
            tableView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            tableView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            tableView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),

            emptyLabel.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: tableView.leadingAnchor, constant: 20),
            emptyLabel.trailingAnchor.constraint(equalTo: tableView.trailingAnchor, constant: -20),
        ])
    }

    public func apply(palette: TypewriterPalette) {
        self.palette = palette

        captureButton.backgroundColor = palette.panelAccent
        captureButton.setTitleColor(.white, for: .normal)

        clearButton.backgroundColor = palette.toolbarChipFill
        clearButton.setTitleColor(palette.panelPrimaryText, for: .normal)

        closeButton.backgroundColor = palette.panelCardFill
        closeButton.setTitleColor(palette.panelPrimaryText, for: .normal)
        closeButton.layer.borderWidth = 0.8
        closeButton.layer.borderColor = palette.panelCardBorder.cgColor

        statusBanner.textColor = palette.panelSecondaryText
        emptyLabel.textColor = palette.panelSecondaryText
        tableView.reloadData()
    }

    public func reload(hasFullAccess: Bool) {
        self.hasFullAccess = hasFullAccess
        items = ClipboardStore.shared.items()
        emptyLabel.isHidden = !items.isEmpty
        if !hasFullAccess {
            emptyLabel.text = "Hãy bật \"Cho phép truy cập đầy đủ\" (Allow Full Access) trong Cài đặt → Bàn phím để đọc và đồng bộ nhiều mục clipboard."
        } else {
            emptyLabel.text = "Chưa có mục nào được lưu.\nSao chép văn bản ở bất kỳ ứng dụng nào rồi nhấn \"+ Lưu clipboard\" để dán lại nhanh như Win + V."
        }
        tableView.reloadData()
    }

    public func flashStatus(_ message: String) {
        statusBanner.text = message
        statusBanner.isHidden = false
        statusBanner.alpha = 1.0
        UIView.animate(withDuration: 0.25, delay: 1.3, options: [], animations: {
            self.statusBanner.alpha = 0.0
        }) { _ in
            self.statusBanner.isHidden = true
        }
    }

    // MARK: - Actions

    @objc private func didTapCapture() {
        delegate?.clipboardPanelDidTapCapture()
    }

    @objc private func didTapClearUnpinned() {
        ClipboardStore.shared.clearUnpinned()
        reload(hasFullAccess: hasFullAccess)
        delegate?.clipboardPanelDidMutateHistory()
        flashStatus("Đã xóa các mục chưa ghim")
    }

    @objc private func didTapClose() {
        delegate?.clipboardPanelDidTapClose()
    }

    // MARK: - UITableViewDataSource & Delegate

    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    public func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        48
    }

    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: ClipboardItemCell.reuseID, for: indexPath) as? ClipboardItemCell else {
            return UITableViewCell()
        }
        let item = items[indexPath.row]
        cell.configure(item: item, palette: palette)
        cell.onPinTapped = { [weak self] in
            guard let self else { return }
            ClipboardStore.shared.togglePin(id: item.id)
            self.reload(hasFullAccess: self.hasFullAccess)
            self.delegate?.clipboardPanelDidMutateHistory()
        }
        cell.onDeleteTapped = { [weak self] in
            guard let self else { return }
            ClipboardStore.shared.delete(id: item.id)
            self.reload(hasFullAccess: self.hasFullAccess)
            self.delegate?.clipboardPanelDidMutateHistory()
        }
        return cell
    }

    public func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.row < items.count else { return }
        let item = items[indexPath.row]
        delegate?.clipboardPanelDidRequestPaste(item.text)
        flashStatus("Đã dán mục #\(indexPath.row + 1)")
    }
}

private final class ClipboardItemCell: UITableViewCell {
    static let reuseID = "ClipboardItemCell"

    var onPinTapped: (() -> Void)?
    var onDeleteTapped: (() -> Void)?

    private let cardView = UIView()
    private let snippetLabel = UILabel()
    private let pinButton = UIButton(type: .system)
    private let deleteButton = UIButton(type: .system)

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        cardView.layer.cornerRadius = 11
        cardView.layer.borderWidth = 0.8
        cardView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(cardView)

        snippetLabel.font = UIFont.systemFont(ofSize: 13.0, weight: .regular)
        snippetLabel.numberOfLines = 2
        snippetLabel.lineBreakMode = .byTruncatingTail
        snippetLabel.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(snippetLabel)

        let iconCfg = UIImage.SymbolConfiguration(pointSize: 12.5, weight: .medium)
        pinButton.setImage(UIImage(systemName: "pin", withConfiguration: iconCfg), for: .normal)
        pinButton.addTarget(self, action: #selector(pinTapped), for: .touchUpInside)
        pinButton.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(pinButton)

        deleteButton.setImage(UIImage(systemName: "xmark.circle.fill", withConfiguration: iconCfg), for: .normal)
        deleteButton.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(deleteButton)

        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 3),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -3),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 2),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -2),

            deleteButton.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -6),
            deleteButton.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            deleteButton.widthAnchor.constraint(equalToConstant: 26),
            deleteButton.heightAnchor.constraint(equalToConstant: 26),

            pinButton.trailingAnchor.constraint(equalTo: deleteButton.leadingAnchor, constant: -2),
            pinButton.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            pinButton.widthAnchor.constraint(equalToConstant: 26),
            pinButton.heightAnchor.constraint(equalToConstant: 26),

            snippetLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 10),
            snippetLabel.trailingAnchor.constraint(equalTo: pinButton.leadingAnchor, constant: -6),
            snippetLabel.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(item: ClipboardItem, palette: TypewriterPalette) {
        cardView.backgroundColor = palette.panelCardFill
        cardView.layer.borderColor = item.isPinned
            ? palette.panelAccent.withAlphaComponent(0.65).cgColor
            : palette.panelCardBorder.cgColor

        snippetLabel.textColor = palette.panelPrimaryText
        snippetLabel.text = item.text.replacingOccurrences(of: "\n", with: " ↵ ")

        let iconCfg = UIImage.SymbolConfiguration(pointSize: 12.5, weight: .medium)
        let pinIcon = item.isPinned ? "pin.fill" : "pin"
        pinButton.setImage(UIImage(systemName: pinIcon, withConfiguration: iconCfg), for: .normal)
        pinButton.tintColor = item.isPinned ? palette.panelAccent : palette.panelSecondaryText
        deleteButton.tintColor = palette.panelSecondaryText
    }

    @objc private func pinTapped() { onPinTapped?() }
    @objc private func deleteTapped() { onDeleteTapped?() }
}
