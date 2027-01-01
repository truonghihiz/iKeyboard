import UIKit

/// Main UIInputViewController for iKeyboard.
/// Pure UIKit + CoreAnimation architecture to stay safely under iOS Keyboard Extension memory limits.
public final class KeyboardViewController: UIInputViewController {
    private enum ActiveSurface {
        case qwerty
        case numpad
        case clipboard
        case emoji
        case quickMenu
    }

    private let trayView = UIView()
    private let trayGradient = CAGradientLayer()
    private let trayTopHighlight = CALayer()

    private let suggestionBar = SuggestionBarView()
    private let bodyContainer = UIView()
    private let rodRigView = MechanicalRodRigView()
    private let qwertyGrid = KeyboardGridView()
    private let numpadGrid = NumpadGridView()
    private let clipboardPanel = ClipboardPanelView()
    private let emojiPanel = EmojiPanelView()
    private let quickMenuView = QuickMenuView()

    private let bottomBar = UIView()
    private let globeButton = UIButton(type: .system)
    private let dismissButton = UIButton(type: .system)

    private let soundEngine = MechanicalSoundEngine()
    private let hapticEngine = HapticEngine()
    private let predictionEngine = WordPredictionEngine()
    private let settings = SharedSettings.shared

    private var heightConstraint: NSLayoutConstraint?
    private var currentPage: KeyboardPage = .letters
    private var shiftState: ShiftState = .shifted
    private var activeSurface: ActiveSurface = .qwerty
    private var manualNumpadOverride = false
    private var lastShiftTapTime: Date = .distantPast
    private var lastSpaceTapTime: Date = .distantPast

    private var resolvedPalette: TypewriterPalette {
        let isDark = traitCollection.userInterfaceStyle == .dark
        return TypewriterPalette.resolve(style: settings.themeStyle, isDarkInterface: isDark)
    }

    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
        applyTheme()
        updateSurfaceVisibility()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateHeightConstraint()
        syncKeyboardTypeFromProxy()
        applyTheme()
        refreshSuggestions()
        hapticEngine.prepare()
        soundEngine.prepareIfNeeded(hasFullAccess: hasFullAccess)
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        trayGradient.frame = trayView.bounds
        trayTopHighlight.frame = CGRect(x: 16, y: 0.5, width: max(0, trayView.bounds.width - 32), height: 1.0)
        CATransaction.commit()
    }

    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applyTheme()
    }

    public override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        syncKeyboardTypeFromProxy()
        autoCapitalizeIfNeeded()
        refreshSuggestions()
    }

    public override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        soundEngine.releaseMemory()
    }

    // MARK: - Setup

    private func setupViews() {
        view.backgroundColor = .clear

        trayView.layer.cornerRadius = 26
        trayView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        trayView.clipsToBounds = true
        trayView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(trayView)

        trayGradient.startPoint = CGPoint(x: 0.5, y: 0.0)
        trayGradient.endPoint = CGPoint(x: 0.5, y: 1.0)
        trayView.layer.insertSublayer(trayGradient, at: 0)
        trayView.layer.addSublayer(trayTopHighlight)

        suggestionBar.delegate = self
        suggestionBar.translatesAutoresizingMaskIntoConstraints = false
        trayView.addSubview(suggestionBar)

        bodyContainer.backgroundColor = .clear
        bodyContainer.translatesAutoresizingMaskIntoConstraints = false
        trayView.addSubview(bodyContainer)

        for sub in [rodRigView, qwertyGrid, numpadGrid, clipboardPanel, emojiPanel, quickMenuView] {
            sub.translatesAutoresizingMaskIntoConstraints = false
            bodyContainer.addSubview(sub)
            NSLayoutConstraint.activate([
                sub.topAnchor.constraint(equalTo: bodyContainer.topAnchor),
                sub.leadingAnchor.constraint(equalTo: bodyContainer.leadingAnchor),
                sub.trailingAnchor.constraint(equalTo: bodyContainer.trailingAnchor),
                sub.bottomAnchor.constraint(equalTo: bodyContainer.bottomAnchor),
            ])
        }

        qwertyGrid.delegate = self
        numpadGrid.delegate = self
        clipboardPanel.delegate = self
        emojiPanel.delegate = self
        quickMenuView.delegate = self

        bottomBar.backgroundColor = .clear
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        trayView.addSubview(bottomBar)

        let bottomIconCfg = UIImage.SymbolConfiguration(pointSize: 19, weight: .regular)
        globeButton.setImage(UIImage(systemName: "globe", withConfiguration: bottomIconCfg), for: .normal)
        globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        globeButton.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.addSubview(globeButton)

        dismissButton.setImage(UIImage(systemName: "keyboard.chevron.compact.down", withConfiguration: bottomIconCfg), for: .normal)
        dismissButton.addTarget(self, action: #selector(didTapDismissKeyboard), for: .touchUpInside)
        dismissButton.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.addSubview(dismissButton)

        NSLayoutConstraint.activate([
            trayView.topAnchor.constraint(equalTo: view.topAnchor),
            trayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            trayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            trayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            suggestionBar.topAnchor.constraint(equalTo: trayView.topAnchor, constant: 2),
            suggestionBar.leadingAnchor.constraint(equalTo: trayView.leadingAnchor),
            suggestionBar.trailingAnchor.constraint(equalTo: trayView.trailingAnchor),
            suggestionBar.heightAnchor.constraint(equalToConstant: 38),

            bodyContainer.topAnchor.constraint(equalTo: suggestionBar.bottomAnchor),
            bodyContainer.leadingAnchor.constraint(equalTo: trayView.leadingAnchor),
            bodyContainer.trailingAnchor.constraint(equalTo: trayView.trailingAnchor),
            bodyContainer.bottomAnchor.constraint(equalTo: bottomBar.topAnchor),

            bottomBar.leadingAnchor.constraint(equalTo: trayView.leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: trayView.trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: trayView.bottomAnchor),
            bottomBar.heightAnchor.constraint(equalToConstant: 44),

            globeButton.leadingAnchor.constraint(equalTo: bottomBar.leadingAnchor, constant: 22),
            globeButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor, constant: -2),
            globeButton.widthAnchor.constraint(equalToConstant: 36),
            globeButton.heightAnchor.constraint(equalToConstant: 36),

            dismissButton.trailingAnchor.constraint(equalTo: bottomBar.trailingAnchor, constant: -22),
            dismissButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor, constant: -2),
            dismissButton.widthAnchor.constraint(equalToConstant: 36),
            dismissButton.heightAnchor.constraint(equalToConstant: 36),
        ])

        updateHeightConstraint()
    }

    private func updateHeightConstraint() {
        let isLandscape = traitCollection.verticalSizeClass == .compact
        let targetHeight: CGFloat = isLandscape ? 236 : 312

        if let existing = heightConstraint {
            existing.constant = targetHeight
        } else {
            let c = view.heightAnchor.constraint(equalToConstant: targetHeight)
            c.priority = .defaultHigh
            c.isActive = true
            heightConstraint = c
        }
    }

    private func syncKeyboardTypeFromProxy() {
        guard !manualNumpadOverride else { return }
        guard activeSurface == .qwerty || activeSurface == .numpad else { return }

        let kType = textDocumentProxy.keyboardType ?? .default
        let wantsNumpad = (kType == .numberPad || kType == .decimalPad || kType == .phonePad || kType == .asciiCapableNumberPad)
        let desired: ActiveSurface = wantsNumpad ? .numpad : .qwerty
        if desired != activeSurface {
            activeSurface = desired
            updateSurfaceVisibility()
        }
    }

    private func applyTheme() {
        let palette = resolvedPalette
        trayGradient.colors = [palette.trayTop.cgColor, palette.trayBottom.cgColor]
        trayTopHighlight.backgroundColor = palette.trayTopHighlight.cgColor

        suggestionBar.apply(palette: palette)
        suggestionBar.updateToolbarState(
            soundEnabled: settings.soundEnabled,
            clipboardOpen: activeSurface == .clipboard,
            menuOpen: activeSurface == .quickMenu
        )

        rodRigView.apply(palette: palette)
        qwertyGrid.configure(page: currentPage, shiftState: shiftState, palette: palette)
        numpadGrid.apply(palette: palette)
        clipboardPanel.apply(palette: palette)
        emojiPanel.apply(palette: palette)
        quickMenuView.refresh(
            palette: palette,
            isNumpad: activeSurface == .numpad,
            telexEnabled: settings.telexEnabled,
            themeStyle: settings.themeStyle,
            clipboardCount: ClipboardStore.shared.items().count
        )

        globeButton.isHidden = !needsInputModeSwitchKey
        globeButton.tintColor = palette.keyLegend
        dismissButton.tintColor = palette.toolbarIcon
    }

    private func updateSurfaceVisibility() {
        let showRig = (activeSurface == .qwerty || activeSurface == .numpad)
        rodRigView.isHidden = !showRig
        rodRigView.mode = (activeSurface == .numpad) ? .numpad : .qwerty

        qwertyGrid.isHidden = (activeSurface != .qwerty)
        numpadGrid.isHidden = (activeSurface != .numpad)
        clipboardPanel.isHidden = (activeSurface != .clipboard)
        emojiPanel.isHidden = (activeSurface != .emoji)
        quickMenuView.isHidden = (activeSurface != .quickMenu)

        suggestionBar.updateToolbarState(
            soundEnabled: settings.soundEnabled,
            clipboardOpen: activeSurface == .clipboard,
            menuOpen: activeSurface == .quickMenu
        )

        if activeSurface == .clipboard {
            if settings.autoCaptureClipboardOnOpen, hasFullAccess,
               let pasted = UIPasteboard.general.string, !pasted.isEmpty {
                ClipboardStore.shared.add(pasted)
            }
            clipboardPanel.reload(hasFullAccess: hasFullAccess)
        } else if activeSurface == .quickMenu {
            quickMenuView.refresh(
                palette: resolvedPalette,
                isNumpad: manualNumpadOverride,
                telexEnabled: settings.telexEnabled,
                themeStyle: settings.themeStyle,
                clipboardCount: ClipboardStore.shared.items().count
            )
        }

        refreshSuggestions()
    }

    private func autoCapitalizeIfNeeded() {
        guard shiftState != .capsLock, currentPage == .letters else { return }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let trimmed = before.trimmingCharacters(in: .whitespaces)
        let shouldCap = trimmed.isEmpty || trimmed.hasSuffix(".") || trimmed.hasSuffix("!") || trimmed.hasSuffix("?") || before.hasSuffix("\n")
        let nextShift: ShiftState = shouldCap ? .shifted : .lowercased
        if nextShift != shiftState {
            shiftState = nextShift
            qwertyGrid.configure(page: currentPage, shiftState: shiftState, palette: resolvedPalette)
        }
    }

    private func refreshSuggestions() {
        let showSuggestions = (activeSurface == .qwerty && currentPage == .letters)
        guard showSuggestions else {
            suggestionBar.setSuggestions([], visible: false)
            return
        }
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        let items = predictionEngine.suggestions(for: context, language: settings.telexEnabled ? "vi_VN" : "en_US")
        suggestionBar.setSuggestions(items, visible: true)
    }

    @objc private func didTapDismissKeyboard() {
        dismissKeyboard()
    }
}

// MARK: - KeyboardGridDelegate

extension KeyboardViewController: KeyboardGridDelegate {
    public func keyboardGridDidTouchDown(spec: KeySpec, normalizedX: CGFloat) {
        switch spec.kind {
        case .space:
            rodRigView.animateSpacebarStroke()
            soundEngine.play(.space, hasFullAccess: hasFullAccess, settings: settings)
            hapticEngine.fire(.space, hasFullAccess: hasFullAccess, settings: settings)
        case .backspace:
            rodRigView.animateStroke(atNormalizedX: normalizedX)
            soundEngine.play(.backspace, hasFullAccess: hasFullAccess, settings: settings)
            hapticEngine.fire(.modifier, hasFullAccess: hasFullAccess, settings: settings)
        case .returnKey:
            rodRigView.animateStroke(atNormalizedX: normalizedX)
            soundEngine.play(.returnDing, hasFullAccess: hasFullAccess, settings: settings)
            hapticEngine.fire(.returnKey, hasFullAccess: hasFullAccess, settings: settings)
        default:
            rodRigView.animateStroke(atNormalizedX: normalizedX)
            soundEngine.play(.letter, hasFullAccess: hasFullAccess, settings: settings)
            hapticEngine.fire(.letter, hasFullAccess: hasFullAccess, settings: settings)
        }
    }

    public func keyboardGridDidTap(spec: KeySpec) {
        switch spec.kind {
        case .character, .decimal:
            guard let text = spec.output else { return }
            insertCharacter(text)

        case .space:
            let now = Date()
            let before = textDocumentProxy.documentContextBeforeInput ?? ""
            if now.timeIntervalSince(lastSpaceTapTime) < 0.35,
               before.hasSuffix(" "),
               let prev = before.dropLast().last, prev.isLetter || prev.isNumber {
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText(". ")
                lastSpaceTapTime = .distantPast
            } else {
                textDocumentProxy.insertText(" ")
                lastSpaceTapTime = now
            }
            if currentPage != .letters {
                currentPage = .letters
                qwertyGrid.configure(page: currentPage, shiftState: shiftState, palette: resolvedPalette)
            }
            autoCapitalizeIfNeeded()
            refreshSuggestions()

        case .returnKey:
            textDocumentProxy.insertText("\n")
            autoCapitalizeIfNeeded()
            refreshSuggestions()

        case .backspace:
            textDocumentProxy.deleteBackward()
            autoCapitalizeIfNeeded()
            refreshSuggestions()

        case .shift:
            let now = Date()
            if shiftState == .shifted && now.timeIntervalSince(lastShiftTapTime) < 0.35 {
                shiftState = .capsLock
            } else if shiftState == .lowercased {
                shiftState = .shifted
            } else {
                shiftState = .lowercased
            }
            lastShiftTapTime = now
            qwertyGrid.configure(page: currentPage, shiftState: shiftState, palette: resolvedPalette)

        case .modeNumbers:
            currentPage = .numbers
            qwertyGrid.configure(page: currentPage, shiftState: shiftState, palette: resolvedPalette)
            refreshSuggestions()

        case .modeLetters:
            currentPage = .letters
            qwertyGrid.configure(page: currentPage, shiftState: shiftState, palette: resolvedPalette)
            refreshSuggestions()

        case .modeSymbols:
            currentPage = .symbols
            qwertyGrid.configure(page: currentPage, shiftState: shiftState, palette: resolvedPalette)
            refreshSuggestions()

        case .emoji:
            activeSurface = .emoji
            updateSurfaceVisibility()
        }
    }

    public func keyboardGridDidRepeatBackspace(wordDelete: Bool) {
        soundEngine.play(.backspace, hasFullAccess: hasFullAccess, settings: settings)
        hapticEngine.fire(.modifier, hasFullAccess: hasFullAccess, settings: settings)

        if wordDelete, let before = textDocumentProxy.documentContextBeforeInput, !before.isEmpty {
            var count = 0
            for ch in before.reversed() {
                count += 1
                if count > 1 && ch.isWhitespace {
                    break
                }
            }
            for _ in 0..<max(1, count) {
                textDocumentProxy.deleteBackward()
            }
        } else {
            textDocumentProxy.deleteBackward()
        }
        refreshSuggestions()
    }

    public func keyboardGridDidMoveCursor(offset: Int) {
        textDocumentProxy.adjustTextPosition(byCharacterOffset: offset)
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
    }

    private func insertCharacter(_ text: String) {
        if settings.telexEnabled, currentPage == .letters, activeSurface == .qwerty {
            let context = textDocumentProxy.documentContextBeforeInput ?? ""
            if let result = VietnameseTelexEngine.transform(contextBeforeCursor: context, typed: text) {
                for _ in 0..<result.deleteCount {
                    textDocumentProxy.deleteBackward()
                }
                textDocumentProxy.insertText(result.insertText)
                finishCharacterInsert()
                return
            }
        }
        textDocumentProxy.insertText(text)
        finishCharacterInsert()
    }

    private func finishCharacterInsert() {
        if shiftState == .shifted {
            shiftState = .lowercased
            qwertyGrid.configure(page: currentPage, shiftState: shiftState, palette: resolvedPalette)
        }
        refreshSuggestions()
    }
}

// MARK: - SuggestionBarDelegate

extension KeyboardViewController: SuggestionBarDelegate {
    public func suggestionBarDidTapMenu() {
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
        activeSurface = (activeSurface == .quickMenu) ? (manualNumpadOverride ? .numpad : .qwerty) : .quickMenu
        updateSurfaceVisibility()
    }

    public func suggestionBarDidTapClipboard() {
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
        activeSurface = (activeSurface == .clipboard) ? (manualNumpadOverride ? .numpad : .qwerty) : .clipboard
        updateSurfaceVisibility()
    }

    public func suggestionBarDidTapSoundToggle() {
        settings.soundEnabled.toggle()
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
        if settings.soundEnabled {
            soundEngine.prepareIfNeeded(hasFullAccess: hasFullAccess)
            soundEngine.play(.letter, hasFullAccess: hasFullAccess, settings: settings)
        }
        suggestionBar.updateToolbarState(
            soundEnabled: settings.soundEnabled,
            clipboardOpen: activeSurface == .clipboard,
            menuOpen: activeSurface == .quickMenu
        )
    }

    public func suggestionBarDidSelectSuggestion(_ suggestion: WordSuggestion) {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let token = predictionEngine.trailingWord(in: before)
        for _ in 0..<token.count {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(suggestion.replacementWord + " ")
        soundEngine.play(.letter, hasFullAccess: hasFullAccess, settings: settings)
        hapticEngine.fire(.letter, hasFullAccess: hasFullAccess, settings: settings)
        autoCapitalizeIfNeeded()
        refreshSuggestions()
    }
}

// MARK: - ClipboardPanelDelegate

extension KeyboardViewController: ClipboardPanelDelegate {
    public func clipboardPanelDidRequestPaste(_ text: String) {
        textDocumentProxy.insertText(text)
        soundEngine.play(.letter, hasFullAccess: hasFullAccess, settings: settings)
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
    }

    public func clipboardPanelDidTapCapture() {
        guard hasFullAccess else {
            clipboardPanel.flashStatus("Cần bật Allow Full Access để đọc clipboard")
            return
        }
        if let copied = UIPasteboard.general.string, !copied.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ClipboardStore.shared.add(copied)
            clipboardPanel.reload(hasFullAccess: hasFullAccess)
            soundEngine.play(.letter, hasFullAccess: hasFullAccess, settings: settings)
            hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
            clipboardPanel.flashStatus("Đã lưu vào danh sách clipboard")
        } else {
            clipboardPanel.flashStatus("Khay nhớ tạm hiện đang trống")
        }
    }

    public func clipboardPanelDidTapClose() {
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
        activeSurface = manualNumpadOverride ? .numpad : .qwerty
        updateSurfaceVisibility()
    }

    public func clipboardPanelDidMutateHistory() {
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
    }
}

// MARK: - EmojiPanelDelegate

extension KeyboardViewController: EmojiPanelDelegate {
    public func emojiPanelDidSelect(_ emoji: String) {
        textDocumentProxy.insertText(emoji)
        soundEngine.play(.letter, hasFullAccess: hasFullAccess, settings: settings)
        hapticEngine.fire(.letter, hasFullAccess: hasFullAccess, settings: settings)
    }

    public func emojiPanelDidTapBackspace() {
        textDocumentProxy.deleteBackward()
        soundEngine.play(.backspace, hasFullAccess: hasFullAccess, settings: settings)
        hapticEngine.fire(.modifier, hasFullAccess: hasFullAccess, settings: settings)
    }

    public func emojiPanelDidTapClose() {
        activeSurface = .qwerty
        updateSurfaceVisibility()
    }
}

// MARK: - QuickMenuDelegate

extension KeyboardViewController: QuickMenuDelegate {
    public func quickMenuDidTapClipboard() {
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
        activeSurface = .clipboard
        updateSurfaceVisibility()
    }

    public func quickMenuDidToggleNumpad() {
        manualNumpadOverride.toggle()
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
        activeSurface = manualNumpadOverride ? .numpad : .qwerty
        updateSurfaceVisibility()
    }

    public func quickMenuDidToggleTelex() {
        settings.telexEnabled.toggle()
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
        quickMenuView.refresh(
            palette: resolvedPalette,
            isNumpad: manualNumpadOverride,
            telexEnabled: settings.telexEnabled,
            themeStyle: settings.themeStyle,
            clipboardCount: ClipboardStore.shared.items().count
        )
    }

    public func quickMenuDidToggleTheme() {
        settings.themeStyle = (settings.themeStyle == .darkmatter) ? .coolSilver : .darkmatter
        hapticEngine.fire(.clipboard, hasFullAccess: hasFullAccess, settings: settings)
        applyTheme()
    }

    public func quickMenuDidClose() {
        activeSurface = manualNumpadOverride ? .numpad : .qwerty
        updateSurfaceVisibility()
    }
}
