import UIKit

/// Skeuomorphic round concave typewriter keycap (or rounded pill for Shift/Backspace/Space/Return)
/// with double metallic bezel, serif typography, and full rectangular hit-testing so typing stays fast.
public final class TypewriterKeyView: UIControl {
    public private(set) var spec: KeySpec
    public var shiftState: ShiftState = .lowercased {
        didSet { updateAppearance(animated: false) }
    }

    private var palette: TypewriterPalette = .coolSilver

    private let capContainer = CALayer()
    private let outerBezelLayer = CAGradientLayer()
    private let innerRimLayer = CALayer()
    private let faceLayer = CAGradientLayer()
    private let titleLabel = UILabel()
    private let subLabel = UILabel()
    private let symbolImageView = UIImageView()

    public var visualInset: UIEdgeInsets = UIEdgeInsets(top: 3, left: 2.5, bottom: 3, right: 2.5)

    public init(spec: KeySpec) {
        self.spec = spec
        super.init(frame: .zero)
        isExclusiveTouch = false
        backgroundColor = .clear
        setupLayers()
        configureContent()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func update(spec: KeySpec) {
        self.spec = spec
        configureContent()
        updateAppearance(animated: false)
        setNeedsLayout()
    }

    public func apply(palette: TypewriterPalette) {
        self.palette = palette
        updateAppearance(animated: false)
    }

    public override var isHighlighted: Bool {
        didSet {
            guard oldValue != isHighlighted else { return }
            updateAppearance(animated: true)
        }
    }

    private func setupLayers() {
        layer.addSublayer(capContainer)
        capContainer.addSublayer(outerBezelLayer)
        capContainer.addSublayer(innerRimLayer)
        capContainer.addSublayer(faceLayer)

        titleLabel.textAlignment = .center
        titleLabel.isUserInteractionEnabled = false
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.72
        addSubview(titleLabel)

        subLabel.textAlignment = .center
        subLabel.isUserInteractionEnabled = false
        subLabel.font = UIFont.systemFont(ofSize: 7.5, weight: .semibold)
        addSubview(subLabel)

        symbolImageView.contentMode = .scaleAspectFit
        symbolImageView.isUserInteractionEnabled = false
        addSubview(symbolImageView)
    }

    private func configureContent() {
        titleLabel.isHidden = false
        symbolImageView.isHidden = true
        subLabel.isHidden = (spec.subLabel == nil || spec.subLabel?.isEmpty == true)
        subLabel.text = spec.subLabel

        switch spec.kind {
        case .backspace:
            titleLabel.isHidden = true
            symbolImageView.isHidden = false
            symbolImageView.image = UIImage(
                systemName: "delete.left",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            )
        case .shift:
            titleLabel.isHidden = true
            symbolImageView.isHidden = false
            let name: String
            switch shiftState {
            case .lowercased: name = "shift"
            case .shifted: name = "shift.fill"
            case .capsLock: name = "capslock.fill"
            }
            symbolImageView.image = UIImage(
                systemName: name,
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            )
        case .returnKey:
            titleLabel.isHidden = true
            symbolImageView.isHidden = false
            symbolImageView.image = UIImage(
                systemName: "return",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            )
        case .emoji:
            titleLabel.isHidden = true
            symbolImageView.isHidden = false
            symbolImageView.image = UIImage(
                systemName: "face.smiling",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .regular)
            )
        case .space:
            titleLabel.text = ""
        default:
            titleLabel.text = spec.label
        }

        // Crisp classic serif typewriter font for characters & digits (exact match to Post 2)
        if spec.kind == .modeNumbers || spec.kind == .modeLetters || spec.kind == .modeSymbols {
            titleLabel.font = Self.serifFont(size: 13.5, weight: .regular)
        } else if spec.subLabel != nil {
            titleLabel.font = Self.serifFont(size: 19.5, weight: .regular)
        } else {
            titleLabel.font = Self.serifFont(size: 18.0, weight: .regular)
        }
    }

    private static func serifFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.serif) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return UIFont(name: "Georgia", size: size) ?? base
    }

    public override func layoutSubviews() {
        super.layoutSubviews()

        let insetRect = bounds.inset(by: visualInset)
        let capFrame: CGRect
        if spec.isPill {
            let h = min(insetRect.height, 40.0)
            capFrame = CGRect(
                x: insetRect.minX,
                y: insetRect.midY - h / 2.0,
                width: insetRect.width,
                height: h
            )
        } else {
            let diameter = min(insetRect.width, insetRect.height, 42.0)
            capFrame = CGRect(
                x: insetRect.midX - diameter / 2.0,
                y: insetRect.midY - diameter / 2.0,
                width: diameter,
                height: diameter
            )
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        capContainer.frame = capFrame
        let cornerRadius = capFrame.height / 2.0

        outerBezelLayer.frame = capContainer.bounds
        outerBezelLayer.cornerRadius = cornerRadius

        let rimRect = capContainer.bounds.insetBy(dx: 1.6, dy: 1.6)
        innerRimLayer.frame = rimRect
        innerRimLayer.cornerRadius = rimRect.height / 2.0

        let faceRect = capContainer.bounds.insetBy(dx: 2.7, dy: 2.7)
        faceLayer.frame = faceRect
        faceLayer.cornerRadius = faceRect.height / 2.0

        capContainer.shadowPath = UIBezierPath(roundedRect: capContainer.bounds, cornerRadius: cornerRadius).cgPath
        CATransaction.commit()

        if let sub = spec.subLabel, !sub.isEmpty {
            titleLabel.frame = CGRect(x: capFrame.minX, y: capFrame.minY + 3, width: capFrame.width, height: capFrame.height * 0.56)
            subLabel.frame = CGRect(x: capFrame.minX, y: capFrame.maxY - 14, width: capFrame.width, height: 10)
        } else {
            titleLabel.frame = capFrame
            subLabel.frame = .zero
        }
        symbolImageView.frame = capFrame.insetBy(dx: 8, dy: 8)
    }

    private func updateAppearance(animated: Bool) {
        if spec.kind == .shift {
            configureContent()
        }

        let isRedBackspace = (spec.kind == .backspace)
        let isShiftLit = (spec.kind == .shift && shiftState != .lowercased)

        let faceTop: UIColor
        let faceBottom: UIColor
        let legendColor: UIColor

        if isRedBackspace {
            faceTop = isHighlighted ? palette.backspacePressedTop : palette.backspaceFaceTop
            faceBottom = isHighlighted ? palette.backspacePressedBottom : palette.backspaceFaceBottom
            legendColor = palette.backspaceIcon
        } else if isHighlighted {
            // Exact pressed-gray concavity seen on key 'Y' in Post 2
            faceTop = palette.keyPressedFaceTop
            faceBottom = palette.keyPressedFaceBottom
            legendColor = palette.keyPressedLegend
        } else if isShiftLit {
            faceTop = palette.keyShiftActiveFaceTop
            faceBottom = palette.keyShiftActiveFaceBottom
            legendColor = palette.keyLegend
        } else {
            faceTop = palette.keyFaceTop
            faceBottom = palette.keyFaceBottom
            legendColor = palette.keyLegend
        }

        let applyBlock = {
            self.outerBezelLayer.colors = isRedBackspace
                ? [self.palette.backspaceBezel.cgColor, self.palette.keyOuterBezelBottom.cgColor]
                : [self.palette.keyOuterBezelTop.cgColor, self.palette.keyOuterBezelBottom.cgColor]
            self.outerBezelLayer.startPoint = CGPoint(x: 0.5, y: 0.0)
            self.outerBezelLayer.endPoint = CGPoint(x: 0.5, y: 1.0)

            self.innerRimLayer.backgroundColor = self.palette.keyInnerRimDark.cgColor

            self.faceLayer.colors = [faceTop.cgColor, faceBottom.cgColor]
            self.faceLayer.startPoint = CGPoint(x: 0.5, y: 0.0)
            self.faceLayer.endPoint = CGPoint(x: 0.5, y: 1.0)

            self.capContainer.shadowColor = self.palette.keyDropShadow.cgColor
            self.capContainer.shadowOpacity = self.isHighlighted ? 0.25 : 1.0
            self.capContainer.shadowRadius = self.isHighlighted ? 1.0 : 3.2
            self.capContainer.shadowOffset = self.isHighlighted
                ? CGSize(width: 0, height: 0.5)
                : CGSize(width: 0, height: 2.6)

            let pressTransform: CGAffineTransform = self.isHighlighted
                ? CGAffineTransform(translationX: 0, y: 2.2).scaledBy(x: 0.94, y: 0.94)
                : .identity
            self.capContainer.setAffineTransform(pressTransform)
            self.titleLabel.transform = pressTransform
            self.subLabel.transform = pressTransform
            self.symbolImageView.transform = pressTransform

            self.titleLabel.textColor = legendColor
            self.subLabel.textColor = self.palette.keySubLegend
            self.symbolImageView.tintColor = legendColor
        }

        if animated {
            UIView.animate(withDuration: 0.06, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction], animations: applyBlock)
        } else {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            applyBlock()
            CATransaction.commit()
        }
    }
}
