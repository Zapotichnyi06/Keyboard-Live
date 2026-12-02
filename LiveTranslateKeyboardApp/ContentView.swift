import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model = SettingsViewModel()

    private var copy: AppCopy {
        AppCopy(language: model.interfaceLanguage)
    }

    private var targetLanguages: [SupportedLanguage] {
        SupportedLanguage.allCases.filter { $0 != model.keyboardLanguage }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    heroCard
                    featureHighlights
                    settingsCard
                    keyCard
                    behaviorCard
                    translationTestCard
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
        .tint(.primary)
        .onAppear(perform: model.refresh)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.refresh() }
            else { model.cancelTest() }
        }
    }

    private var heroCard: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.black

            Image(systemName: "keyboard.fill")
                .font(.system(size: 118))
                .foregroundStyle(.white.opacity(0.08))
                .offset(x: 24, y: 22)

            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    languagePill
                    Spacer(minLength: 8)
                    heroStatusPill
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(copy.text(.heroTitle))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(copy.text(.heroSubtitle))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.86))
                        .fixedSize(horizontal: false, vertical: true)
                }

                heroPreview
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .frame(minHeight: 318)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Color.black.opacity(0.22), radius: 18, y: 12)
    }

    private var languagePill: some View {
        Text("\(model.keyboardLanguage.shortName)  ->  \(model.targetLanguage.shortName)")
            .font(.caption.weight(.bold))
            .tracking(0.8)
            .foregroundStyle(.white.opacity(0.95))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white.opacity(0.17), in: Capsule())
    }

    private var heroStatusPill: some View {
        Label(
            model.hasSavedKey ? copy.text(.ready) : copy.text(.notConfigured),
            systemImage: model.hasSavedKey ? "checkmark.circle.fill" : "circle.dotted"
        )
        .font(.caption.weight(.semibold))
        .foregroundStyle(.white.opacity(0.94))
        .lineLimit(1)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.white.opacity(0.15), in: Capsule())
    }

    private var heroPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(.white)

                Text(heroPreviewTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))

                Spacer(minLength: 8)
            }

            HStack(alignment: .bottom, spacing: 10) {
                chatBubble(text: model.keyboardLanguage.nativeName, style: .source)
                Image(systemName: "arrow.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.72))
                    .padding(.bottom, 12)
                chatBubble(text: model.targetLanguage.nativeName, style: .target)
            }
        }
        .padding(14)
        .background(.white.opacity(0.13), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 1)
        }
    }

    private var featureHighlights: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
            spacing: 10
        ) {
            ForEach(highlightItems) { item in
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: item.icon)
                        .font(.headline)
                        .foregroundStyle(item.color)
                        .frame(width: 34, height: 34)
                        .background(item.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(item.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
                .background(Color(uiColor: .secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color(uiColor: .separator).opacity(0.12), lineWidth: 1)
                }
            }
        }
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
                    Picker(copy.text(.interfaceLanguage), selection: $model.interfaceLanguage) {
                        ForEach(SupportedLanguage.allCases) { language in
                            Text(language.nativeName).tag(language)
                        }
                    }
                }

                Divider()

                selectionRow(title: copy.text(.keyboardLanguage)) {
                    Picker(copy.text(.keyboardLanguage), selection: $model.keyboardLanguage) {
                        ForEach(SupportedLanguage.allCases) { language in
                            Text(language.nativeName).tag(language)
                        }
                    }
                }

                Divider()

                selectionRow(title: copy.text(.translateTo)) {
                    Picker(copy.text(.translateTo), selection: $model.targetLanguage) {
                        ForEach(targetLanguages) { language in
                            Text(language.nativeName).tag(language)
                        }
                    }
                }

                Divider()

                selectionRow(title: copy.text(.provider)) {
                    Picker(copy.text(.provider), selection: $model.selectedProvider) {
                        ForEach(AIProvider.allCases) { provider in
                            Text(provider.displayName).tag(provider)
                        }
                    }
                }
            }
        }
    }

    private var behaviorCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 14) {
                selectionRow(title: copy.feature(.style)) {
                    Picker(copy.feature(.style), selection: $model.style) {
                        ForEach(TranslationStyle.allCases, id: \.self) { style in
                            Text(copy.text(style.titleKey)).tag(style)
                        }
                    }
                }
                Divider()
                TextField(copy.feature(.model), text: $model.modelID)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityLabel(copy.feature(.model))
                Text(copy.feature(.modelNote)).font(.footnote).foregroundStyle(.secondary)
                Divider()
                Toggle(copy.feature(.preview), isOn: $model.preview)
                Toggle(copy.feature(.doubleSpace), isOn: $model.doubleSpace)
                Toggle(copy.feature(.autoCapitalization), isOn: $model.autoCapitalization)
                Text(copy.feature(.privacy)).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private var translationTestCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 14) {
                Text(copy.feature(.tryTranslation)).font(.headline)
                TextField(copy.feature(.testText), text: $model.sampleText, axis: .vertical)
                    .lineLimit(3...6)
                    .padding(12)
                    .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 12))
                Text(copy.feature(.testNote)).font(.footnote).foregroundStyle(.secondary)
                HStack {
                    Button(action: model.testTranslation) {
                        Label(copy.feature(.translate), systemImage: "character.book.closed")
                    }
                    .disabled(model.isTesting || model.sampleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if model.isTesting {
                        ProgressView()
                        Button(copy.feature(.cancel), action: model.cancelTest)
                    }
                }
                if let error = model.testError {
                    Label(error, systemImage: "exclamationmark.circle.fill")
                        .font(.footnote)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                if let translation = model.sampleTranslation {
                    Text(translation).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var keyCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 16) {
                cardTitle(
                    icon: "key.fill",
                    title: "\(model.selectedProvider.displayName) API key",
                    subtitle: copy.text(.keySubtitle)
                )

                statusBadge

                SecureField(
                    model.hasSavedKey
                        ? copy.text(.replaceKey)
                        : "\(copy.text(.enterKey)) (\(model.selectedProvider.keyPlaceholder))",
                    text: $model.apiKey
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.subheadline)
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color(uiColor: .separator).opacity(0.35), lineWidth: 1)
                }

                Button(action: model.saveKey) {
                    Label(
                        model.hasSavedKey ? copy.text(.updateKey) : copy.text(.saveKey),
                        systemImage: "lock.shield.fill"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                }
                .buttonStyle(PrimaryButtonStyle())

                if model.hasSavedKey {
                    Button(copy.text(.deleteKey), role: .destructive, action: model.deleteKey)
                        .foregroundStyle(.primary)
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                }

                if let message = model.message {
                    Label(message, systemImage: model.isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(
                            Color.primary.opacity(0.09),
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
                    .background(Color(uiColor: .systemBackground))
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
                    .foregroundStyle(.primary)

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
            model.hasSavedKey ? copy.text(.ready) : copy.text(.notConfigured),
            systemImage: model.hasSavedKey ? "checkmark.circle.fill" : "circle.dotted"
        )
        .font(.caption.weight(.semibold))
        .foregroundStyle(.primary)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            (model.hasSavedKey ? Color.primary : Color.secondary).opacity(0.1),
            in: Capsule()
        )
    }

    private var heroPreviewTitle: String {
        switch model.interfaceLanguage {
        case .english: return "Built for real chats"
        case .french: return "Pensé pour les vrais messages"
        case .russian: return "Для живой переписки"
        case .ukrainian: return "Для живого листування"
        }
    }

    private var highlightItems: [FeatureHighlight] {
        switch model.interfaceLanguage {
        case .english:
            return [
                FeatureHighlight(id: "chat", icon: "message.fill", title: "Works in chats", subtitle: "In apps that allow custom keyboards.", color: .primary),
                FeatureHighlight(id: "languages", icon: "globe", title: "4 languages", subtitle: "English, French, Russian, Ukrainian.", color: .primary),
                FeatureHighlight(id: "secure", icon: "lock.shield.fill", title: "Private key", subtitle: "Stored locally in Keychain.", color: .primary),
                FeatureHighlight(id: "quick", icon: "bolt.fill", title: "Fast setup", subtitle: "Choose languages and provider once.", color: .primary)
            ]
        case .french:
            return [
                FeatureHighlight(id: "chat", icon: "message.fill", title: "Dans les messages", subtitle: "Dans les apps acceptant ce clavier.", color: .primary),
                FeatureHighlight(id: "languages", icon: "globe", title: "4 langues", subtitle: "Anglais, français, russe, ukrainien.", color: .primary),
                FeatureHighlight(id: "secure", icon: "lock.shield.fill", title: "Clé privée", subtitle: "Stockée localement dans Keychain.", color: .primary),
                FeatureHighlight(id: "quick", icon: "bolt.fill", title: "Configuration rapide", subtitle: "Langues et fournisseur une seule fois.", color: .primary)
            ]
        case .russian:
            return [
                FeatureHighlight(id: "chat", icon: "message.fill", title: "Работает в чатах", subtitle: "В приложениях с поддержкой сторонних клавиатур.", color: .primary),
                FeatureHighlight(id: "languages", icon: "globe", title: "4 языка", subtitle: "Английский, французский, русский, украинский.", color: .primary),
                FeatureHighlight(id: "secure", icon: "lock.shield.fill", title: "Ключ защищен", subtitle: "Хранится локально в Keychain.", color: .primary),
                FeatureHighlight(id: "quick", icon: "bolt.fill", title: "Быстрая настройка", subtitle: "Языки и провайдер выбираются один раз.", color: .primary)
            ]
        case .ukrainian:
            return [
                FeatureHighlight(id: "chat", icon: "message.fill", title: "Працює в чатах", subtitle: "У застосунках із підтримкою сторонніх клавіатур.", color: .primary),
                FeatureHighlight(id: "languages", icon: "globe", title: "4 мови", subtitle: "Англійська, французька, російська, українська.", color: .primary),
                FeatureHighlight(id: "secure", icon: "lock.shield.fill", title: "Ключ захищено", subtitle: "Зберігається локально в Keychain.", color: .primary),
                FeatureHighlight(id: "quick", icon: "bolt.fill", title: "Швидке налаштування", subtitle: "Мови та провайдер один раз.", color: .primary)
            ]
        }
    }

    private func chatBubble(text: String, style: PreviewBubbleStyle) -> some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(style == .target ? Color.black : .white.opacity(0.95))
            .lineLimit(2)
            .minimumScaleFactor(0.82)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                style == .target ? .white.opacity(0.92) : .white.opacity(0.16),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
    }

    private func cardTitle(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(.primary)
                .frame(width: 38, height: 38)
                .background(Color.primary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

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
                .foregroundStyle(.primary)
                .frame(width: 24, height: 24)
                .background(Color.primary.opacity(0.1), in: Circle())

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

}

private struct FeatureHighlight: Identifiable {
    let id: String
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
}

private enum PreviewBubbleStyle {
    case source
    case target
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
            .foregroundStyle(Color(uiColor: .systemBackground))
            .background(Color.primary, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
