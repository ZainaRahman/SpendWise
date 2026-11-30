//
//  EmptyStateView.swift
//  SpendWise
//
//  Small feedback views:
//  • EmptyStateView – picture + message when a list has nothing to show
//    (ContentUnavailableView does this on iOS 17, so iOS 16 needs our own).
//  • MessageBanner – a coloured strip for errors, warnings and "saved" messages.
//

import SwiftUI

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

/// A rounded strip with an icon and a message.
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

struct EmptyStateView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            EmptyStateView(systemImage: "tray", title: "No expenses yet",
                           message: "Tap + to add your first expense.",
                           actionTitle: "Add expense") {}
            MessageBanner(style: .warning, title: "Close to your budget",
                          message: "This will put you at 92% of your monthly budget.")
        }
        .padding()
        .screenBackground()
    }
}
