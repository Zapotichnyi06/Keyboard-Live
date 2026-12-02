import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model = SettingsViewModel()
    @State private var selectedTab: Screen = .translate
    private enum Screen: Hashable { case translate, keyboard, settings }
    private var copy: AppCopy { model.copy }

    var body: some View {
        TabView(selection: $selectedTab) {
            TranslationScreen(model: model) { selectedTab = .settings }
                .tabItem { Label(copy.ui(.translateTab), systemImage: "character.bubble") }
                .tag(Screen.translate)
            KeyboardSettingsScreen(model: model)
                .tabItem { Label(copy.ui(.keyboardTab), systemImage: "keyboard") }
                .tag(Screen.keyboard)
            ConnectionSettingsScreen(model: model)
                .tabItem { Label(copy.ui(.settingsTab), systemImage: "slider.horizontal.3") }
                .tag(Screen.settings)
        }
        .tint(.primary)
        .onAppear(perform: model.refresh)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.refresh() }
            else { model.cancelTest() }
        }
        .onChange(of: selectedTab) { _, tab in
            if tab != .translate && model.isTesting { model.cancelTest() }
        }
    }
}

private struct TranslationScreen: View {
    @ObservedObject var model: SettingsViewModel
    var configure: () -> Void
    @FocusState private var editing: Bool
    private var copy: AppCopy { model.copy }
    private var canTranslate: Bool {
        model.hasSavedKey && !model.sampleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && model.sampleText.count <= 4_000
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    languageSelector.padding(.top, 12)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(copy.feature(.style)).font(.subheadline.weight(.medium))
                        Picker(copy.feature(.style), selection: $model.style) {
                            ForEach(TranslationStyle.allCases, id: \.self) { style in
                                Text(copy.text(style.titleKey)).tag(style)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    inputCard
                    if !model.hasSavedKey { connectionPrompt }
                    Button {
                        editing = false
                        if model.isTesting { model.cancelTest() }
                        else { model.testTranslation() }
                    } label: {
                        HStack(spacing: 10) {
                            if model.isTesting { ProgressView().tint(Color(uiColor: .systemBackground)) }
                            Text(copy.feature(model.isTesting ? .cancel : .translate))
                            Spacer()
                            Image(systemName: model.isTesting ? "xmark" : "arrow.right")
                        }
                    }
                    .buttonStyle(MonochromeButtonStyle())
                    .disabled(!canTranslate && !model.isTesting)
                    resultCard
                    VStack(alignment: .leading, spacing: 8) {
                        Text(model.selectedProvider.displayName).font(.caption.weight(.semibold))
                        Text(copy.feature(.testNote)).font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Keyboard Live")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(copy.ui(.done)) { editing = false }
                }
            }
        }
    }

    private var languageSelector: some View {
        HStack(spacing: 8) {
            languageMenu(source: true)
            Button(action: model.swapLanguages) {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.body.weight(.medium))
                    .frame(width: 44, height: 44)
                    .background(Color.primary.opacity(0.06), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(copy.ui(.swapLanguages))
            languageMenu(source: false)
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }

    private func languageMenu(source: Bool) -> some View {
        let language = source ? model.keyboardLanguage : model.targetLanguage
        return Menu {
            if source {
                Picker(copy.ui(.inputLanguage), selection: $model.keyboardLanguage) {
                    ForEach(SupportedLanguage.allCases) { Text($0.nativeName).tag($0) }
                }
            } else {
                Picker(copy.text(.translateTo), selection: $model.targetLanguage) {
                    ForEach(SupportedLanguage.allCases.filter { $0 != model.keyboardLanguage }) {
                        Text($0.nativeName).tag($0)
                    }
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(source ? copy.ui(.inputLanguage) : copy.text(.translateTo))
                    .font(.caption).foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    Text(language.nativeName).font(.subheadline.weight(.semibold))
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
                }
                .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("\(source ? copy.ui(.inputLanguage) : copy.text(.translateTo)): \(language.nativeName)")
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(copy.feature(.original)).font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(model.sampleText.count) / 4000")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    .accessibilityLabel("\(model.sampleText.count) / 4000")
            }
            ZStack(alignment: .topLeading) {
                if model.sampleText.isEmpty {
                    Text(copy.ui(.inputPlaceholder))
                        .font(.body).foregroundStyle(.secondary)
                        .padding(.top, 8).padding(.leading, 5)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                TextEditor(text: $model.sampleText)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .focused($editing)
                    .accessibilityLabel(copy.feature(.original))
            }
            .frame(height: 140)
            if model.sampleText.count > 4_000 {
                Label(copy.feature(.inputTooLong), systemImage: "exclamationmark.circle")
                    .font(.footnote)
            }
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }

    private var connectionPrompt: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(copy.ui(.connectTitle), systemImage: "key.horizontal")
                .font(.subheadline.weight(.semibold))
            Text(copy.ui(.connectMessage)).font(.footnote).foregroundStyle(.secondary)
            Button(copy.ui(.configure), action: configure)
                .font(.subheadline.weight(.semibold)).frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.primary.opacity(0.15)))
    }

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(copy.ui(.resultTitle)).font(.subheadline.weight(.semibold))
                Spacer()
                Text(model.targetLanguage.shortName).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
            if let error = model.testError {
                Label(error, systemImage: "exclamationmark.circle.fill")
                    .font(.body).accessibilityAddTraits(.updatesFrequently)
            } else if let result = model.sampleTranslation {
                Text(result).font(.body).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text(copy.ui(.resultPlaceholder)).foregroundStyle(.secondary).font(.body)
                    .frame(maxWidth: .infinity, minHeight: 60, alignment: .topLeading)
            }
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct KeyboardSettingsScreen: View {
    @ObservedObject var model: SettingsViewModel
    private var copy: AppCopy { model.copy }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "keyboard").font(.system(size: 32, weight: .light)).padding(.bottom, 6)
                        Text(copy.ui(.keyboardTitle)).font(.title2.weight(.bold))
                        Text(copy.ui(.keyboardSubtitle)).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 12)
                }
                Section {
                    setupStep(1, text: copy.ui(.setupOne))
                    setupStep(2, text: copy.ui(.setupTwo))
                    setupStep(3, text: copy.ui(.setupThree))
                    Button(action: openSettings) {
                        HStack { Text(copy.ui(.setupOpen)); Spacer(); Image(systemName: "arrow.up.right") }
                            .fontWeight(.semibold).frame(minHeight: 32)
                    }
                } header: { Text(copy.ui(.setupHeading)) }
                  footer: { Text(copy.feature(.accessNote)) }
                Section {
                    Toggle(copy.feature(.preview), isOn: $model.preview)
                } header: { Text(copy.ui(.translationHeading)) }
                  footer: { Text(copy.feature(.limitation)) }
                Section(copy.ui(.typingHeading)) {
                    Toggle(copy.feature(.autoCapitalization), isOn: $model.autoCapitalization)
                    Toggle(copy.feature(.doubleSpace), isOn: $model.doubleSpace)
                }
                Section {
                    Label(copy.feature(.privacy), systemImage: "hand.raised")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(copy.ui(.keyboardTab))
        }
    }

    private func setupStep(_ number: Int, text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text("\(number)").font(.caption.weight(.semibold)).monospacedDigit()
                .frame(width: 26, height: 26)
                .background(Color.primary.opacity(0.06), in: Circle())
                .accessibilityHidden(true)
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 3)
        }
        .padding(.vertical, 5)
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

private struct ConnectionSettingsScreen: View {
    @ObservedObject var model: SettingsViewModel
    @State private var confirmRemoval = false
    @FocusState private var enteringKey: Bool
    private var copy: AppCopy { model.copy }

    var body: some View {
        NavigationStack {
            Form {
                Section(copy.ui(.providerHeading)) {
                    Picker(copy.text(.provider), selection: $model.selectedProvider) {
                        ForEach(AIProvider.allCases) { Text($0.displayName).tag($0) }
                    }
                }
                Section {
                    HStack {
                        Label(copy.ui(.apiKey), systemImage: "key.horizontal")
                        Spacer()
                        Text(copy.text(model.hasSavedKey ? .ready : .notConfigured))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    SecureField(model.hasSavedKey ? copy.text(.replaceKey) : model.selectedProvider.keyPlaceholder,
                                text: $model.apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($enteringKey)
                        .privacySensitive()
                        .accessibilityLabel(copy.ui(.apiKey))
                    Button {
                        enteringKey = false
                        model.saveKey()
                    } label: {
                        Label(copy.text(model.hasSavedKey ? .updateKey : .saveKey), systemImage: "lock.shield")
                            .fontWeight(.semibold).frame(minHeight: 30)
                    }
                    .disabled(model.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if model.hasSavedKey {
                        Button(copy.ui(.removeKey)) { confirmRemoval = true }
                            .foregroundStyle(.secondary).frame(minHeight: 30)
                    }
                    if let message = model.message {
                        Label(message, systemImage: model.isError ? "exclamationmark.circle" : "checkmark.circle")
                            .font(.footnote).accessibilityAddTraits(.updatesFrequently)
                    }
                } header: { Text(copy.ui(.connectionHeading)) }
                  footer: { Text(copy.text(.secureKeyNote)) }
                Section {
                    DisclosureGroup(copy.ui(.advanced)) {
                        TextField(copy.ui(.modelHeading), text: $model.modelID)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .font(.subheadline.monospaced())
                            .accessibilityLabel(copy.ui(.modelHeading))
                        Text(copy.feature(.modelNote)).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section(copy.ui(.appearanceHeading)) {
                    Picker(copy.ui(.appLanguage), selection: $model.interfaceLanguage) {
                        ForEach(SupportedLanguage.allCases) { Text($0.nativeName).tag($0) }
                    }
                }
                Section(copy.ui(.aboutHeading)) {
                    Link(destination: URL(string: "https://github.com/Zapotichnyi06/Keyboard-Live")!) {
                        HStack { Text(copy.ui(.project)); Spacer(); Image(systemName: "arrow.up.right") }
                    }
                    LabeledContent(copy.ui(.license), value: "Apache 2.0")
                    LabeledContent("Keyboard Live", value: version)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(copy.ui(.settingsTab))
            .confirmationDialog(copy.ui(.removeKeyTitle), isPresented: $confirmRemoval, titleVisibility: .visible) {
                Button(copy.ui(.removeKey), role: .destructive, action: model.deleteKey)
                Button(copy.feature(.cancel), role: .cancel) {}
            } message: { Text(copy.ui(.removeKeyMessage)) }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(copy.ui(.done)) { enteringKey = false }
                }
            }
        }
    }

    private var version: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}

private struct MonochromeButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(isEnabled ? Color(uiColor: .systemBackground) : Color.secondary)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(isEnabled ? Color.primary : Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
