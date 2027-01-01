import UIKit

/// 3x4 Mechanical Typewriter Numpad matching @soybonjour Post 1 (Dec 18, 2026):
/// Round concave digit keys with T9 sub-letters, decimal point, and red pill Backspace.
public final class NumpadGridView: UIView {
    public weak var delegate: KeyboardGridDelegate?

    private var rows: [[TypewriterKeyView]] = []
    private var palette: TypewriterPalette = .coolSilver
    private var backspaceRepeatTimer: Timer?

    public override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        buildKeys()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildKeys() {
        for rowSpecs in KeyLayout.numpadRows {
            var rowViews: [TypewriterKeyView] = []
            for spec in rowSpecs {
                let kv = TypewriterKeyView(spec: spec)
                kv.visualInset = UIEdgeInsets(top: 4, left: 6, bottom: 4, right: 6)
                kv.addTarget(self, action: #selector(handleTouchDown(_:)), for: .touchDown)
                kv.addTarget(self, action: #selector(handleTouchUpInside(_:)), for: .touchUpInside)
                kv.addTarget(self, action: #selector(handleTouchCancel(_:)), for: [.touchUpOutside, .touchCancel, .touchDragExit])
                addSubview(kv)
                rowViews.append(kv)
            }
            rows.append(rowViews)
        }
    }

    public func apply(palette: TypewriterPalette) {
        self.palette = palette
        for row in rows {
            for kv in row {
                kv.apply(palette: palette)
            }
        }
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 20, bounds.height > 40 else { return }

        let topPad: CGFloat = 14.0
        let bottomPad: CGFloat = 10.0
        let sidePad: CGFloat = bounds.width * 0.08
        let usableW = bounds.width - sidePad * 2.0
        let usableH = bounds.height - topPad - bottomPad
        let colW = usableW / 3.0
        let rowH = usableH / 4.0

        for (r, rowViews) in rows.enumerated() {
            let y = topPad + CGFloat(r) * rowH
            for (c, kv) in rowViews.enumerated() {
                let x = sidePad + CGFloat(c) * colW
                if kv.spec.isPill {
                    let pillW = min(colW - 14.0, 74.0)
                    kv.frame = CGRect(x: x + (colW - pillW) / 2.0, y: y, width: pillW, height: rowH)
                } else {
                    kv.frame = CGRect(x: x, y: y, width: colW, height: rowH)
                }
            }
        }
    }

    @objc private func handleTouchDown(_ sender: TypewriterKeyView) {
        let normalizedX = bounds.width > 0 ? sender.center.x / bounds.width : 0.5
        delegate?.keyboardGridDidTouchDown(spec: sender.spec, normalizedX: normalizedX)
        if sender.spec.kind == .backspace {
            backspaceRepeatTimer?.invalidate()
            backspaceRepeatTimer = Timer.scheduledTimer(withTimeInterval: 0.42, repeats: false) { [weak self] _ in
                self?.backspaceRepeatTimer = Timer.scheduledTimer(withTimeInterval: 0.09, repeats: true) { [weak self] _ in
                    self?.delegate?.keyboardGridDidRepeatBackspace(wordDelete: false)
                }
            }
        }
    }

    @objc private func handleTouchUpInside(_ sender: TypewriterKeyView) {
        backspaceRepeatTimer?.invalidate()
        backspaceRepeatTimer = nil
        delegate?.keyboardGridDidTap(spec: sender.spec)
    }

    @objc private func handleTouchCancel(_ sender: TypewriterKeyView) {
        backspaceRepeatTimer?.invalidate()
        backspaceRepeatTimer = nil
    }
}
