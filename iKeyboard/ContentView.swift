import SwiftUI
import UIKit

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            PlaygroundView()
                .tabItem {
                    Label("Gõ thử", systemImage: "keyboard")
                }
                .tag(0)

            ClipboardManagerView()
                .tabItem {
                    Label("Clipboard", systemImage: "doc.on.clipboard")
                }
                .tag(1)

            SettingsAndSetupView()
                .tabItem {
                    Label("Cài đặt", systemImage: "slider.horizontal.3")
                }
                .tag(2)
        }
        .tint(Color(red: 0.85, green: 0.18, blue: 0.13))
    }
}

// MARK: - Playground Tab (Matches @soybonjour Post 1 & Post 2 testing flows)

private struct PlaygroundView: View {
    @State private var noteText = ""
    @State private var weightText = "73.1"
    @State private var mode: Int = 0
    @State private var isKeyboardInstalled = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    statusBanner

                    Picker("Chế độ thử", selection: $mode) {
                        Text("Ghi chú (QWERTY)").tag(0)
                        Text("Nhập số (Numpad 3×4)").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if mode == 0 {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("How are you feeling today?")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            TextEditor(text: $noteText)
                                .font(.system(size: 18, design: .serif))
                                .frame(minHeight: 150)
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(Color(.secondarySystemBackground))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color(red: 0.85, green: 0.18, blue: 0.13).opacity(0.45), lineWidth: 1.2)
                                )

                            HStack {
                                Button("Xóa nháp") { noteText = "" }
                                    .font(.footnote.weight(.medium))
                                Spacer()
                                Button("Lưu vào Clipboard") {
                                    if !noteText.isEmpty {
                                        ClipboardStore.shared.add(noteText)
                                    }
                                }
                                .font(.footnote.weight(.semibold))
                            }
                        }
                    } else {
                        VStack(spacing: 14) {
                            Text("Health log · Weight (kg)")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            TextField("0.0", text: $weightText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.center)
                                .font(.system(size: 42, weight: .light, design: .rounded))
                                .padding(.vertical, 16)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(Color(.secondarySystemBackground))
                                )

                            Text("Chạm vào ô số phía trên để mở tự động giao diện Numpad 3×4 cơ khí.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                    }

                    tipCard
                }
                .padding()
            }
            .navigationTitle("iKeyboard")
            .onAppear(perform: checkKeyboardEnabled)
        }
    }

    private var statusBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: isKeyboardInstalled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(isKeyboardInstalled ? .green : .orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(isKeyboardInstalled ? "Đã kích hoạt iKeyboard" : "Chưa bật bàn phím iKeyboard")
                    .font(.subheadline.weight(.semibold))
                Text(isKeyboardInstalled
                     ? "Nhấn giữ biểu tượng quả cầu 🌐 khi gõ để chọn iKeyboard."
                     : "Vào tab Cài đặt để xem hướng dẫn bật trong Cài đặt iOS.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemBackground))
        )
    }

    private var tipCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Mẹo dùng nhanh", systemImage: "sparkles")
                .font(.subheadline.weight(.semibold))
            Text("• Nhấn icon Clipboard trên thanh gợi ý để lưu và dán nhiều mục như Win + V.")
            Text("• Nhấn icon 2×2 góc trái để bật/tắt Tiếng Việt Telex, đổi Numpad 3×4 hoặc chuyển Darkmatter.")
            Text("• Vuốt trái/phải trên phím Space để di chuyển con trỏ văn bản.")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.tertiarySystemBackground))
        )
    }

    private func checkKeyboardEnabled() {
        let bundlePrefix = "com.ikeyboard.app"
        let modes = UITextInputMode.activeInputModes
        isKeyboardInstalled = modes.contains { mode in
            if let identifier = mode.value(forKey: "identifier") as? String {
                return identifier.contains(bundlePrefix)
            }
            return false
        }
    }
}

// MARK: - Clipboard Manager Tab (Win + V Companion)

private struct ClipboardManagerView: View {
    @State private var items: [ClipboardItem] = []
    @State private var newSnippet = ""
    @State private var feedbackText: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    TextField("Thêm đoạn văn bản mẫu nhanh...", text: $newSnippet)
                        .textFieldStyle(.roundedBorder)
                    Button("Thêm") {
                        if ClipboardStore.shared.add(newSnippet) != nil {
                            newSnippet = ""
                            reload()
                            showFeedback("Đã thêm vào danh sách clipboard")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newSnippet.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(.horizontal)
                .padding(.vertical, 10)

                if let feedbackText {
                    Text(feedbackText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 6)
                }

                List {
                    if items.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "doc.on.clipboard")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                            Text("Danh sách Clipboard đang trống")
                                .font(.headline)
                            Text("Nhấn \"Lưu từ Clipboard\" ở góc trên hoặc thêm mẫu văn bản để dán nhanh ngay trên bàn phím.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(items) { item in
                            HStack(alignment: .top, spacing: 10) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.text)
                                        .font(.subheadline)
                                        .lineLimit(3)
                                    Text(item.createdAt, style: .relative)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    ClipboardStore.shared.togglePin(id: item.id)
                                    reload()
                                } label: {
                                    Image(systemName: item.isPinned ? "pin.fill" : "pin")
                                        .foregroundStyle(item.isPinned ? .red : .secondary)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    UIPasteboard.general.string = item.text
                                    showFeedback("Đã chép lại vào khay nhớ tạm hệ thống")
                                } label: {
                                    Image(systemName: "doc.on.doc")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { offsets in
                            for idx in offsets {
                                ClipboardStore.shared.delete(id: items[idx].id)
                            }
                            reload()
                        }
                    }
                }
            }
            .navigationTitle("Clipboard (Win+V)")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Xóa tạm") {
                        ClipboardStore.shared.clearUnpinned()
                        reload()
                        showFeedback("Đã xóa các mục chưa ghim")
                    }
                    .disabled(items.allSatisfy { $0.isPinned })
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if let text = UIPasteboard.general.string,
                           ClipboardStore.shared.add(text) != nil {
                            reload()
                            showFeedback("Đã lưu nội dung vừa sao chép")
                        } else {
                            showFeedback("Khay nhớ tạm hệ thống hiện trống")
                        }
                    } label: {
                        Label("Lưu từ Clipboard", systemImage: "plus.circle.fill")
                    }
                }
            }
            .onAppear(perform: reload)
        }
    }

    private func reload() {
        items = ClipboardStore.shared.items()
    }

    private func showFeedback(_ msg: String) {
        feedbackText = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if feedbackText == msg {
                feedbackText = nil
            }
        }
    }
}

// MARK: - Settings & Setup Guide Tab

private struct SettingsAndSetupView: View {
    @State private var themeStyle: KeyboardThemeStyle = SharedSettings.shared.themeStyle
    @State private var soundEnabled: Bool = SharedSettings.shared.soundEnabled
    @State private var soundVolume: Float = SharedSettings.shared.soundVolume
    @State private var bellOnReturn: Bool = SharedSettings.shared.bellOnReturn
    @State private var hapticEnabled: Bool = SharedSettings.shared.hapticEnabled
    @State private var telexEnabled: Bool = SharedSettings.shared.telexEnabled
    @State private var autoCaptureClipboard: Bool = SharedSettings.shared.autoCaptureClipboardOnOpen

    var body: some View {
        NavigationStack {
            Form {
                Section("Giao diện bàn phím") {
                    Picker("Chủ đề", selection: $themeStyle) {
                        ForEach(KeyboardThemeStyle.allCases, id: \.self) { style in
                            Text(style.displayName).tag(style)
                        }
                    }
                    .onChange(of: themeStyle) { SharedSettings.shared.themeStyle = $0 }
                }

                Section("Phản hồi cơ khí (cần Allow Full Access)") {
                    Toggle("Âm thanh máy đánh chữ (click, clack)", isOn: $soundEnabled)
                        .onChange(of: soundEnabled) { SharedSettings.shared.soundEnabled = $0 }

                    if soundEnabled {
                        HStack {
                            Text("Âm lượng")
                            Slider(value: $soundVolume, in: 0.1...1.0)
                                .onChange(of: soundVolume) { SharedSettings.shared.soundVolume = $0 }
                        }
                        Toggle("Tiếng chuông \"ding!\" khi nhấn Return", isOn: $bellOnReturn)
                            .onChange(of: bellOnReturn) { SharedSettings.shared.bellOnReturn = $0 }
                    }

                    Toggle("Rung xúc giác (Haptic)", isOn: $hapticEnabled)
                        .onChange(of: hapticEnabled) { SharedSettings.shared.hapticEnabled = $0 }
                }

                Section("Bộ gõ & Clipboard") {
                    Toggle("Bật gõ Tiếng Việt Telex", isOn: $telexEnabled)
                        .onChange(of: telexEnabled) { SharedSettings.shared.telexEnabled = $0 }

                    Toggle("Tự đọc Clipboard khi mở bảng Win+V", isOn: $autoCaptureClipboard)
                        .onChange(of: autoCaptureClipboard) { SharedSettings.shared.autoCaptureClipboardOnOpen = $0 }

                    Text("Tắt tùy chọn tự đọc để tránh thông báo dán của iOS 16+; bạn vẫn có thể nhấn \"+ Lưu clipboard\" thủ công bất cứ lúc nào.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Hướng dẫn kích hoạt trên iPhone") {
                    Label("1. Mở Cài đặt iOS → Cài đặt chung → Bàn phím", systemImage: "1.circle.fill")
                    Label("2. Chọn Bàn phím → Thêm bàn phím mới → iKeyboard", systemImage: "2.circle.fill")
                    Label("3. Chạm iKeyboard → Bật \"Cho phép truy cập đầy đủ\"", systemImage: "3.circle.fill")
                    Button("Mở Cài đặt iOS ngay") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
            .navigationTitle("Cài đặt")
        }
    }
}
