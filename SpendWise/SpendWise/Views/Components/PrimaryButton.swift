//
//  PrimaryButton.swift
//  SpendWise
//
//  The full-width gradient button used for every main action
//  (Log In, Sign Up, Save Expense, Save Budget). Shows a spinner while loading.
//

import SwiftUI

struct PrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var isLoading = false
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                // The label stays in the layout (just invisible) while loading,
                // so the button never changes size.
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

/// Shrinks the button slightly while it is pressed: a subtle, native-feeling animation.
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct PrimaryButton_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 16) {
            PrimaryButton(title: "Log In") {}
            PrimaryButton(title: "Saving", isLoading: true) {}
            PrimaryButton(title: "Save Changes", systemImage: "checkmark", isDisabled: true) {}
        }
        .padding()
    }
}
