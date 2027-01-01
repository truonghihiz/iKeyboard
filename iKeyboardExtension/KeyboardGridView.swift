import UIKit

public protocol KeyboardGridDelegate: AnyObject {
    func keyboardGridDidTouchDown(spec: KeySpec, normalizedX: CGFloat)
    func keyboardGridDidTap(spec: KeySpec)
    func keyboardGridDidRepeatBackspace(wordDelete: Bool)
    func keyboardGridDidMoveCursor(offset: Int)
}

/// Responsive 4-row typewriter key grid for QWERTY, 123, and #+= pages.
/// Includes repeatable Backspace acceleration and Spacebar swipe-to-move-cursor.
public final class KeyboardGridView: UIView {
    public weak var delegate: KeyboardGridDelegate?

    private var rows: [[TypewriterKeyView]] = []
    private var rowSpecs: [[KeySpec]] = []
    private var palette: TypewriterPalette = .coolSilver
    private var shiftState: ShiftState = .lowercased

    private var backspaceRepeatTimer: Timer?
    private var backspaceHoldStart: Date?
    private var spacePanAccumulator: CGFloat = 0

    public override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func configure(page: KeyboardPage, shiftState: ShiftState, palette: TypewriterPalette) {
        self.shiftState = shiftState
        self.palette = palette
        let newSpecs = KeyLayout.rows(for: page, shiftState: shiftState)

        // Reuse existing key views if row structure matches to avoid layout thrashing on Shift toggle.
        let sameShape = rows.count == newSpecs.count && zip(rows, newSpecs).allSatisfy { $0.count == $1.count }
        rowSpecs = newSpecs

        if sameShape {
            for r in rows.indices {
                for c in rows[r].indices {
                    let keyView = rows[r][c]
                    keyView.shiftState = shiftState
                    keyView.update(spec: newSpecs[r][c])
                    keyView.apply(palette: palette)
                }
            }
            return
        }

        // Rebuild views for a different page shape.
        rows.flatMap { $0 }.forEach { $0.removeFromSuperview() }
        rows.removeAll()

        for row in newSpecs {
            var keyViews: [TypewriterKeyView] = []
            for spec in row {
                let kv = TypewriterKeyView(spec: spec)
                kv.shiftState = shiftState
                kv.apply(palette: palette)
                attachActions(to: kv)
                addSubview(kv)
                keyViews.append(kv)
            }
            rows.append(keyViews)
        }
        setNeedsLayout()
    }

    public func apply(palette: TypewriterPalette) {
        self.palette = palette
        for row in rows {
            for kv in row {
                kv.apply(palette: palette)
            }
        }
    }

    private func attachActions(to keyView: TypewriterKeyView) {
        keyView.addTarget(self, action: #selector(handleTouchDown(_:)), for: .touchDown)
        keyView.addTarget(self, action: #selector(handleTouchUpInside(_:)), for: .touchUpInside)
        keyView.addTarget(self, action: #selector(handleTouchCancel(_:)), for: [.touchUpOutside, .touchCancel, .touchDragExit])

        if keyView.spec.kind == .space {
            let pan = UIPanGestureRecognizer(target: self, action: #selector(handleSpacePan(_:)))
            pan.cancelsTouchesInView = false
            keyView.addGestureRecognizer(pan)
        }
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 20, bounds.height > 40, !rows.isEmpty else { return }

        let topPadding: CGFloat = 14.0 // Leaves dark hinge hooks exposed neatly above Q-P row
        let bottomPadding: CGFloat = 18.0 // Leaves Spacebar dual spring struts visible below Row 4
        let sidePadding: CGFloat = 4.0
        let usableWidth = bounds.width - sidePadding * 2.0
        let usableHeight = bounds.height - topPadding - bottomPadding
        let rowHeight = usableHeight / CGFloat(rows.count)

        for (rIndex, rowViews) in rows.enumerated() {
            let specs = rowSpecs[rIndex]
            let y = topPadding + CGFloat(rIndex) * rowHeight

            if rIndex == 1 && specs.count == 9 {
                // Row 2 (A-L) is symmetrically inset by half a key width just like native iOS & Post 2.
                let unitWidth = usableWidth / 10.0
                let startX = sidePadding + unitWidth * 0.5
                for (cIndex, kv) in rowViews.enumerated() {
                    kv.frame = CGRect(x: startX + CGFloat(cIndex) * unitWidth, y: y, width: unitWidth, height: rowHeight)
                }
            } else {
                let totalWeight = specs.reduce(CGFloat(0)) { $0 + $1.weight }
                var x = sidePadding
                for (cIndex, kv) in rowViews.enumerated() {
                    let w = usableWidth * (specs[cIndex].weight / max(1.0, totalWeight))
                    kv.frame = CGRect(x: x, y: y, width: w, height: rowHeight)
                    x += w
                }
            }
        }
    }

    // MARK: - Touch Handlers

    @objc private func handleTouchDown(_ sender: TypewriterKeyView) {
        let normalizedX = bounds.width > 0 ? sender.center.x / bounds.width : 0.5
        delegate?.keyboardGridDidTouchDown(spec: sender.spec, normalizedX: normalizedX)

        if sender.spec.kind == .backspace {
            startBackspaceRepeat()
        }
    }

    @objc private func handleTouchUpInside(_ sender: TypewriterKeyView) {
        stopBackspaceRepeat()
        delegate?.keyboardGridDidTap(spec: sender.spec)
    }

    @objc private func handleTouchCancel(_ sender: TypewriterKeyView) {
        stopBackspaceRepeat()
    }

    private func startBackspaceRepeat() {
        stopBackspaceRepeat()
        backspaceHoldStart = Date()
        backspaceRepeatTimer = Timer.scheduledTimer(withTimeInterval: 0.42, repeats: false) { [weak self] _ in
            guard let self else { return }
            self.backspaceRepeatTimer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: true) { [weak self] _ in
                guard let self else { return }
                let heldSeconds = Date().timeIntervalSince(self.backspaceHoldStart ?? Date())
                self.delegate?.keyboardGridDidRepeatBackspace(wordDelete: heldSeconds > 1.5)
            }
        }
    }

    private func stopBackspaceRepeat() {
        backspaceRepeatTimer?.invalidate()
        backspaceRepeatTimer = nil
        backspaceHoldStart = nil
    }

    @objc private func handleSpacePan(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began:
            spacePanAccumulator = 0
        case .changed:
            let translation = gesture.translation(in: self)
            gesture.setTranslation(.zero, in: self)
            spacePanAccumulator += translation.x
            let step: CGFloat = 11.0
            if abs(spacePanAccumulator) >= step {
                let offset = Int(spacePanAccumulator / step)
                spacePanAccumulator -= CGFloat(offset) * step
                delegate?.keyboardGridDidMoveCursor(offset: offset)
            }
        default:
            spacePanAccumulator = 0
        }
    }
}
