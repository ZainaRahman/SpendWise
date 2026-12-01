import SwiftUI

struct CustomTextField: View {
    let placeholder: String
    let icon: String
    @Binding var text: String
    var isSecure = false
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType? = nil
    var capitalization: TextInputAutocapitalization = .sentences
    var errorMessage: String? = nil
    @State private var isRevealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundStyle(errorMessage == nil ? Theme.primary : Theme.danger)
                    .frame(width: 22)
                    .accessibilityHidden(true)

                Group {
                    if isSecure && !isRevealed {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                    }
                }
                .keyboardType(keyboard)
                .textContentType(contentType)
                .textInputAutocapitalization(isSecure ? .never : capitalization)
                .autocorrectionDisabled(isSecure || keyboard == .emailAddress)

                if isSecure {
                    Button {
                        isRevealed.toggle()
                    } label: {
                        Image(systemName: isRevealed ? "eye.slash" : "eye")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isRevealed ? "Hide password" : "Show password")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(minHeight: 54)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous)
                    .stroke(errorMessage == nil ? Theme.border : Theme.danger, lineWidth: 1)
            )

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Theme.danger)
                    .padding(.leading, 4)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: errorMessage)
    }
}

struct NoteTextField: View {
    let placeholder: String
    @Binding var text: String
    var errorMessage: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "note.text")
                    .foregroundStyle(Theme.primary)
                    .frame(width: 22)
                    .padding(.top, 2)
                    .accessibilityHidden(true)

                TextField(placeholder, text: $text, axis: .vertical)
                    .lineLimit(2...5)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous)
                    .stroke(errorMessage == nil ? Theme.border : Theme.danger, lineWidth: 1)
            )

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Theme.danger)
                    .padding(.leading, 4)
            }
        }
    }
}

struct AmountInputView: View {
    var title = "Amount"
    @Binding var amountText: String
    var errorMessage: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Formatters.currencySymbol)
                    .font(.system(.title, design: .rounded).weight(.semibold))
                    .foregroundStyle(Theme.primary)

                TextField("0", text: $amountText)
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .keyboardType(.decimalPad)
                    .minimumScaleFactor(0.6)
                    .accessibilityLabel(title)
                    .onChange(of: amountText) { newValue in
                        let cleaned = Self.sanitize(newValue)
                        if cleaned != newValue {
                            amountText = cleaned
                        }
                    }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous)
                    .stroke(errorMessage == nil ? Theme.border : Theme.danger, lineWidth: 1)
            )

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Theme.danger)
                    .padding(.leading, 4)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: errorMessage)
    }

    static func sanitize(_ text: String) -> String {
        var result = ""
        var hasSeparator = false
        var wholeDigits = 0
        var decimals = 0

        for character in text {
            if let digit = character.wholeNumberValue, character.isNumber, digit < 10 {
                if hasSeparator {
                    guard decimals < 2 else { continue }
                    decimals += 1
                } else {
                    guard wholeDigits < 9 else { continue }
                    wholeDigits += 1
                }
                result.append(String(digit))
            } else if (character == "." || character == ",") && !hasSeparator {
                hasSeparator = true
                result.append(result.isEmpty ? "0." : ".")
            }
        }
        return result
    }
}

struct CategoryPickerView: View {
    let categories: [Category]
    @Binding var selectedID: String

    private var selected: Category? {
        categories.first { $0.id == selectedID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Category")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                if let selected {
                    CategoryIconView(category: selected, size: 34)
                        .transition(.scale.combined(with: .opacity))
                        .id(selected.id)
                }

                Picker("Category", selection: $selectedID) {
                    ForEach(categories) { category in
                        Text(category.name)
                            .tag(category.id)
                    }
                }
                .pickerStyle(.menu)
                .tint(.primary)
                .labelsHidden()

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 54)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedID)
        }
    }
}

struct PrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var isLoading = false
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                HStack(spacing: 8) {
                    if let systemImage {
                        Image(systemName: systemImage)
                    }
                    Text(title)
                }
                .opacity(isLoading ? 0 : 1)

                if isLoading {
                    ProgressView()
                        .tint(.white)
                }
            }
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Theme.brandGradient,
                        in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
            .shadow(color: Theme.primary.opacity(isDisabled ? 0 : 0.3), radius: 12, x: 0, y: 6)
            .opacity(isDisabled ? 0.45 : 1)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(isDisabled || isLoading)
        .accessibilityLabel(isLoading ? "\(title), in progress" : title)
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct AppLogoView: View {
    var size: CGFloat = 88

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.brandGradient)
                .shadow(color: Theme.primary.opacity(0.35), radius: 16, x: 0, y: 8)

            Image(systemName: "wallet.pass.fill")
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Theme.primary.opacity(0.1))
                    .frame(width: 104, height: 104)
                Image(systemName: systemImage)
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundStyle(Theme.brandGradient)
            }
            .accessibilityHidden(true)

            Text(title)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if let actionTitle, let action {
                Button(action: action) {
                    Label(actionTitle, systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.primary)
                .padding(.top, 4)
            }
        }
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
    }
}

struct MessageBanner: View {
    enum Style {
        case error, warning, success

        var color: Color {
            switch self {
            case .error: return Theme.danger
            case .warning: return Theme.warning
            case .success: return Theme.success
            }
        }

        var icon: String {
            switch self {
            case .error: return "exclamationmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .success: return "checkmark.circle.fill"
            }
        }
    }

    let style: Style
    var title: String? = nil
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: style.icon)
                .foregroundStyle(style.color)
                .font(.body.weight(.semibold))

            VStack(alignment: .leading, spacing: 2) {
                if let title {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                }
                Text(message)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(style.color.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous)
                .stroke(style.color.opacity(0.35), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}
