//
//  CustomTextField.swift
//  SpendWise
//
//  A rounded text field with an icon on the left. Used for email, password,
//  name and expense title. With `isSecure: true` it becomes a SecureField
//  with an eye button to show or hide the password.
//

import SwiftUI

struct CustomTextField: View {
    let placeholder: String
    let icon: String

    /// @Binding: the text is OWNED by the parent screen (its @State). This child can read
    /// it and write to it, and the parent sees every change straight away.
    @Binding var text: String

    var isSecure = false
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType? = nil
    var capitalization: TextInputAutocapitalization = .sentences
    var errorMessage: String? = nil

    /// @State: purely local UI state (is the password visible?). No other view needs it.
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

/// The multi-line sibling of CustomTextField, used for the optional note.
struct NoteTextField: View {
    let placeholder: String
    /// @Binding: the note text belongs to the parent form.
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

                // `axis: .vertical` (iOS 16) lets the field grow up to 5 lines.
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

struct CustomTextField_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 16) {
            CustomTextField(placeholder: "Email", icon: "envelope.fill", text: .constant("name@example.com"))
            CustomTextField(placeholder: "Password", icon: "lock.fill", text: .constant("secret"), isSecure: true)
            CustomTextField(placeholder: "Name", icon: "person.fill", text: .constant(""),
                            errorMessage: "Please enter your name.")
            NoteTextField(placeholder: "Note (optional)", text: .constant(""))
        }
        .padding()
        .screenBackground()
    }
}
