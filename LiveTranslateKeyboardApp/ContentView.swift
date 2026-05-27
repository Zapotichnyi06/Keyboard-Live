import SwiftUI
import UIKit

struct ContentView: View {
    @State private var interfaceLanguage = AppSettings.interfaceLanguage
    @State private var keyboardLanguage = AppSettings.keyboardLanguage
    @State private var targetLanguage = AppSettings.targetLanguage
    @State private var selectedProvider = AppSettings.provider
    @State private var apiKey = ""
    @State private var hasSavedKey = false
    @State private var message: String?
    @State private var isError = false

    private var copy: AppCopy {
        AppCopy(language: interfaceLanguage)
    }

    private var targetLanguages: [SupportedLanguage] {
        SupportedLanguage.allCases.filter { $0 != keyboardLanguage }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    heroCard
                    settingsCard
                    keyCard
                    setupCard
                    limitationsCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Keyboard - Live")
            .navigationBarTitleDisplayMode(.inline)
        }
        .tint(.blue)
        .onAppear(perform: refreshScreen)
        .onChange(of: interfaceLanguage) { _, language in
            AppSettings.interfaceLanguage = language
            message = nil
        }
        .onChange(of: keyboardLanguage) { _, language in
            if targetLanguage == language {
                targetLanguage = AppSettings.fallbackTarget(for: language)
            }
            AppSettings.saveLanguages(keyboard: language, target: targetLanguage)
        }
        .onChange(of: targetLanguage) { _, language in
            AppSettings.saveLanguages(keyboard: keyboardLanguage, target: language)
        }
        .onChange(of: selectedProvider) { _, provider in
            AppSettings.provider = provider
            apiKey = ""
            message = nil
            refreshKeyStatus()
        }
    }

    private var heroCard: some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(
                colors: [Color(red: 0.08, green: 0.34, blue: 0.93), Color(red: 0.26, green: 0.53, blue: 1.0)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Image(systemName: "character.book.closed.fill")
                .font(.system(size: 74))
                .foregroundStyle(.white.opacity(0.09))
                .offset(x: 14, y: -4)

            VStack(alignment: .leading, spacing: 14) {
                Text("\(keyboardLanguage.shortName)  →  \(targetLanguage.shortName)")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.95))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.17), in: Capsule())

                Text(copy.text(.heroTitle))
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)

                Text(copy.text(.heroSubtitle))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.84))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .frame(minHeight: 188)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .blue.opacity(0.18), radius: 16, y: 10)
    }

    private var settingsCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 14) {
                cardTitle(
                    icon: "slider.horizontal.3",
                    title: copy.text(.settingsTitle),
                    subtitle: copy.text(.settingsSubtitle)
                )

                selectionRow(title: copy.text(.interfaceLanguage)) {
                    Picker(copy.text(.interfaceLanguage), selection: $interfaceLanguage) {
                        ForEach(SupportedLanguage.allCases) { language in
                            Text(language.nativeName).tag(language)
                        }
                    }
                }

                Divider()

                selectionRow(title: copy.text(.keyboardLanguage)) {
                    Picker(copy.text(.keyboardLanguage), selection: $keyboardLanguage) {
                        ForEach(SupportedLanguage.allCases) { language in
                            Text(language.nativeName).tag(language)
                        }
                    }
                }

                Divider()

                selectionRow(title: copy.text(.translateTo)) {
                    Picker(copy.text(.translateTo), selection: $targetLanguage) {
                        ForEach(targetLanguages) { language in
                            Text(language.nativeName).tag(language)
                        }
                    }
                }

                Divider()

                selectionRow(title: copy.text(.provider)) {
                    Picker(copy.text(.provider), selection: $selectedProvider) {
                        ForEach(AIProvider.allCases) { provider in
                            Text(provider.displayName).tag(provider)
                        }
                    }
                }
            }
        }
    }

    private var keyCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 16) {
                cardTitle(
                    icon: "key.fill",
                    title: "\(selectedProvider.displayName) API key",
                    subtitle: copy.text(.keySubtitle)
                )

                statusBadge

                SecureField(
                    hasSavedKey
                        ? copy.text(.replaceKey)
                        : "\(copy.text(.enterKey)) (\(selectedProvider.keyPlaceholder))",
                    text: $apiKey
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.subheadline)
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(Color(uiColor: .secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color(uiColor: .separator).opacity(0.35), lineWidth: 1)
                }

                Button(action: saveKey) {
                    Label(
                        hasSavedKey ? copy.text(.updateKey) : copy.text(.saveKey),
                        systemImage: "lock.shield.fill"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                }
                .buttonStyle(PrimaryButtonStyle())

                if hasSavedKey {
                    Button(copy.text(.deleteKey), role: .destructive, action: deleteKey)
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                }

                if let message {
                    Label(message, systemImage: isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(isError ? .red : .green)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(
                            (isError ? Color.red : Color.green).opacity(0.09),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                }

                Label(copy.text(.secureKeyNote), systemImage: "checkmark.shield")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var setupCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 18) {
                cardTitle(
                    icon: "keyboard.fill",
                    title: copy.text(.setupTitle),
                    subtitle: copy.text(.setupSubtitle)
                )

                VStack(alignment: .leading, spacing: 14) {
                    step("1", copy.text(.setupStepOne))
                    step("2", copy.text(.setupStepTwo))
                    step("3", copy.text(.setupStepThree))
                }

                Button(action: openSettings) {
                    HStack {
                        Text(copy.text(.openSettings))
                        Spacer()
                        Image(systemName: "arrow.up.right")
                    }
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 16)
                    .frame(height: 50)
                    .background(Color(uiColor: .secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)

                Text(copy.text(.accessNote))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var limitationsCard: some View {
        AppCard {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.blue)

                VStack(alignment: .leading, spacing: 6) {
                    Text(copy.text(.usefulToKnow))
                        .font(.subheadline.weight(.semibold))

                    Text(copy.text(.limitation))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var statusBadge: some View {
        Label(
            hasSavedKey ? copy.text(.ready) : copy.text(.notConfigured),
            systemImage: hasSavedKey ? "checkmark.circle.fill" : "circle.dotted"
        )
        .font(.caption.weight(.semibold))
        .foregroundStyle(hasSavedKey ? .green : .secondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            (hasSavedKey ? Color.green : Color.secondary).opacity(0.1),
            in: Capsule()
        )
    }

    private func cardTitle(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(.blue)
                .frame(width: 38, height: 38)
                .background(Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func selectionRow<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.subheadline)
            Spacer(minLength: 8)
            content()
                .pickerStyle(.menu)
                .labelsHidden()
        }
    }

    private func step(_ number: String, _ text: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Text(number)
                .font(.caption.weight(.bold))
                .foregroundStyle(.blue)
                .frame(width: 24, height: 24)
                .background(Color.blue.opacity(0.1), in: Circle())

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    private func refreshScreen() {
        interfaceLanguage = AppSettings.interfaceLanguage
        keyboardLanguage = AppSettings.keyboardLanguage
        targetLanguage = AppSettings.targetLanguage
        selectedProvider = AppSettings.provider

        do {
            try SharedKeychain.migrateLegacyCredentials()
        } catch {
            show(copy.storageMessage(for: error), error: true)
        }
        refreshKeyStatus()
    }

    private func refreshKeyStatus() {
        do {
            hasSavedKey = try SharedKeychain.readAPIKey(for: selectedProvider) != nil
        } catch {
            hasSavedKey = false
            show(copy.storageMessage(for: error), error: true)
        }
    }

    private func saveKey() {
        let value = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else {
            show(copy.text(.keyEmpty), error: true)
            return
        }

        do {
            try SharedKeychain.saveAPIKey(value, for: selectedProvider)
            apiKey = ""
            hasSavedKey = true
            show(copy.text(.keySaved), error: false)
        } catch {
            show(copy.storageMessage(for: error), error: true)
        }
    }

    private func deleteKey() {
        do {
            try SharedKeychain.deleteAPIKey(for: selectedProvider)
            apiKey = ""
            hasSavedKey = false
            show(copy.text(.keyDeleted), error: false)
        } catch {
            show(copy.storageMessage(for: error), error: true)
        }
    }

    private func show(_ text: String, error: Bool) {
        message = text
        isError = error
    }
}

private struct AppCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color(uiColor: .separator).opacity(0.14), lineWidth: 1)
            }
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .background(
                LinearGradient(
                    colors: [.blue, Color(red: 0.23, green: 0.50, blue: 1.0)],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .opacity(configuration.isPressed ? 0.88 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
    }
}

#Preview {
    ContentView()
}
