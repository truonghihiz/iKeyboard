import UIKit

public enum MechanicalRigMode: Equatable {
    case qwerty
    case numpad
}

/// Renders the signature exposed vertical metallic key-levers directly behind the keys,
/// dark arched hinge hooks above Row 1, dual Spacebar spring struts below Row 4,
/// and horizontal crossbars for the 3x4 Numpad — matching @soybonjour's Posts 1 & 2.
public final class MechanicalRodRigView: UIView {
    public var mode: MechanicalRigMode = .qwerty {
        didSet {
            if oldValue != mode {
                rebuildLayers()
            }
        }
    }

    private var palette: TypewriterPalette = .coolSilver
    private var rodLayers: [CAGradientLayer] = []
    private var hingeLayers: [CAShapeLayer] = []
    private var crossbarLayers: [CAGradientLayer] = []
    private var spaceStrutLayers: [CALayer] = []
    private var rodXPositions: [CGFloat] = []

    public override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func apply(palette: TypewriterPalette) {
        self.palette = palette
        rebuildLayers()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        rebuildLayers()
    }

    /// Animates the closest vertical steel rod plunging downward and springing back on key press.
    public func animateStroke(atNormalizedX normalizedX: CGFloat) {
        guard !rodLayers.isEmpty, bounds.width > 1 else { return }
        let targetX = normalizedX * bounds.width
        var bestIdx = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for (i, x) in rodXPositions.enumerated() {
            let d = abs(x - targetX)
            if d < bestDist {
                bestDist = d
                bestIdx = i
            }
        }
        plungeLayer(rodLayers[bestIdx], distance: 5.0)
        // Subtle sympathetic micro-motion on adjacent linkage rod for realistic mechanical feel.
        if bestIdx + 1 < rodLayers.count, abs(rodXPositions[bestIdx + 1] - targetX) < 16 {
            plungeLayer(rodLayers[bestIdx + 1], distance: 2.2)
        }
    }

    /// Animates the dual mechanical stabilizer struts under the Spacebar.
    public func animateSpacebarStroke() {
        for strut in spaceStrutLayers {
            plungeLayer(strut, distance: 3.5)
        }
    }

    private func plungeLayer(_ layer: CALayer, distance: CGFloat) {
        let key = "rodPlunge"
        layer.removeAnimation(forKey: key)

        let anim = CAKeyframeAnimation(keyPath: "transform.translation.y")
        anim.values = [0.0, distance, distance * 0.72, -0.6, 0.0]
        anim.keyTimes = [0.0, 0.24, 0.42, 0.82, 1.0]
        anim.duration = 0.145
        anim.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .linear),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeOut),
        ]
        layer.add(anim, forKey: key)
    }

    private func rebuildLayers() {
        layer.sublayers?.forEach { $0.removeFromSuperlayer() }
        rodLayers.removeAll()
        hingeLayers.removeAll()
        crossbarLayers.removeAll()
        spaceStrutLayers.removeAll()
        rodXPositions.removeAll()

        guard bounds.width > 20, bounds.height > 40 else { return }

        switch mode {
        case .qwerty:
            buildQwertyRig()
        case .numpad:
            buildNumpadRig()
        }
    }

    private func buildQwertyRig() {
        let rodCount = 18
        let horizontalInset = bounds.width * 0.115
        let usableWidth = bounds.width - (horizontalInset * 2.0)
        let topY: CGFloat = 2.0
        let bottomY: CGFloat = bounds.height - 14.0
        let rodWidth: CGFloat = 2.8

        for i in 0..<rodCount {
            let t = CGFloat(i) / CGFloat(max(1, rodCount - 1))
            let x = horizontalInset + t * usableWidth
            rodXPositions.append(x)

            // Alternate slight vertical stem depth to mimic real stacked typewriter linkages.
            let extraBottom: CGFloat = (i % 3 == 0) ? 0.0 : -8.0
            let rodHeight = max(20, (bottomY + extraBottom) - (topY + 5.0))

            let rod = makeSteelRodLayer(frame: CGRect(x: x - rodWidth / 2.0, y: topY + 5.0, width: rodWidth, height: rodHeight))
            layer.addSublayer(rod)
            rodLayers.append(rod)

            // Dark arched hinge hook right at the top rail (matches Post 2 top hook row).
            let hinge = makeHingeHookLayer(centerX: x, topY: topY)
            layer.addSublayer(hinge)
            hingeLayers.append(hinge)
        }

        // Subtle secondary side guide rods under outer Q/A/Shift and P/L/Backspace columns.
        let outerPositions: [CGFloat] = [bounds.width * 0.055, bounds.width * 0.945]
        for x in outerPositions {
            let rod = makeSteelRodLayer(frame: CGRect(x: x - 1.2, y: bounds.height * 0.18, width: 2.4, height: bounds.height * 0.56))
            layer.addSublayer(rod)
        }

        // Dual Spacebar stabilizer struts + miniature coil housings peeking below Row 4.
        let strutPairs: [CGFloat] = [bounds.width * 0.36, bounds.width * 0.64]
        let strutY = bounds.height - 20.0
        for cx in strutPairs {
            let container = CALayer()
            container.frame = CGRect(x: cx - 16, y: strutY, width: 32, height: 20)

            // Left & right twin steel guide pins
            let leftPin = makeSteelRodLayer(frame: CGRect(x: 2, y: 0, width: 2.6, height: 18))
            let rightPin = makeSteelRodLayer(frame: CGRect(x: 27, y: 0, width: 2.6, height: 18))
            container.addSublayer(leftPin)
            container.addSublayer(rightPin)

            // Small coiled spring bracket between pins
            let coil = CAShapeLayer()
            let coilPath = UIBezierPath(roundedRect: CGRect(x: 7, y: 2, width: 18, height: 7), cornerRadius: 2.0)
            coil.path = coilPath.cgPath
            coil.fillColor = palette.rodMid.cgColor
            coil.strokeColor = palette.rodShadow.cgColor
            coil.lineWidth = 0.8
            container.addSublayer(coil)

            // Vertical coil ridges
            for rx in stride(from: 10, through: 22, by: 3) {
                let ridge = CALayer()
                ridge.frame = CGRect(x: CGFloat(rx), y: 2.5, width: 1.0, height: 6.0)
                ridge.backgroundColor = palette.rodHighlight.withAlphaComponent(0.75).cgColor
                container.addSublayer(ridge)
            }

            layer.addSublayer(container)
            spaceStrutLayers.append(container)
        }
    }

    private func buildNumpadRig() {
        // Post 1 Numpad 3x4: 13 continuous vertical steel rods + 2 dark horizontal crossbars.
        let rodCount = 13
        let horizontalInset = bounds.width * 0.145
        let usableWidth = bounds.width - (horizontalInset * 2.0)
        let topY: CGFloat = 2.0
        let rodWidth: CGFloat = 3.0
        let rodHeight = max(30, bounds.height - 10.0)

        for i in 0..<rodCount {
            let t = CGFloat(i) / CGFloat(max(1, rodCount - 1))
            let x = horizontalInset + t * usableWidth
            rodXPositions.append(x)

            let rod = makeSteelRodLayer(frame: CGRect(x: x - rodWidth / 2.0, y: topY + 5.0, width: rodWidth, height: rodHeight - (i % 2 == 0 ? 0 : 8)))
            layer.addSublayer(rod)
            rodLayers.append(rod)

            let hinge = makeHingeHookLayer(centerX: x, topY: topY)
            layer.addSublayer(hinge)
            hingeLayers.append(hinge)
        }

        // Two dark horizontal mechanical crossbars linking rows (exactly like Post 1).
        let barYRatios: [CGFloat] = [0.22, 0.64]
        for ratio in barYRatios {
            let bar = CAGradientLayer()
            bar.frame = CGRect(
                x: horizontalInset - 8,
                y: bounds.height * ratio,
                width: usableWidth + 16,
                height: 5.5
            )
            bar.colors = [
                palette.rodHighlight.cgColor,
                palette.crossbarColor.cgColor,
                palette.rodShadow.cgColor,
            ]
            bar.startPoint = CGPoint(x: 0.5, y: 0.0)
            bar.endPoint = CGPoint(x: 0.5, y: 1.0)
            bar.cornerRadius = 2.5
            bar.shadowColor = UIColor.black.cgColor
            bar.shadowOpacity = 0.28
            bar.shadowOffset = CGSize(width: 0, height: 1.5)
            bar.shadowRadius = 2.0
            layer.addSublayer(bar)
            crossbarLayers.append(bar)
        }
    }

    private func makeSteelRodLayer(frame: CGRect) -> CAGradientLayer {
        let rod = CAGradientLayer()
        rod.frame = frame
        rod.colors = [
            palette.rodShadow.cgColor,
            palette.rodHighlight.cgColor,
            palette.rodMid.cgColor,
            palette.rodShadow.cgColor,
        ]
        rod.locations = [0.0, 0.35, 0.68, 1.0]
        rod.startPoint = CGPoint(x: 0.0, y: 0.5)
        rod.endPoint = CGPoint(x: 1.0, y: 0.5)
        rod.cornerRadius = frame.width / 2.0
        rod.shadowColor = UIColor.black.cgColor
        rod.shadowOpacity = 0.26
        rod.shadowOffset = CGSize(width: 1.2, height: 1.0)
        rod.shadowRadius = 1.6
        return rod
    }

    private func makeHingeHookLayer(centerX: CGFloat, topY: CGFloat) -> CAShapeLayer {
        let hook = CAShapeLayer()
        let rect = CGRect(x: centerX - 2.3, y: topY, width: 4.6, height: 9.0)
        hook.path = UIBezierPath(roundedRect: rect, cornerRadius: 2.3).cgPath
        hook.fillColor = palette.hingeSlotDark.cgColor
        hook.strokeColor = palette.hingeRing.cgColor
        hook.lineWidth = 0.8
        return hook
    }
}
