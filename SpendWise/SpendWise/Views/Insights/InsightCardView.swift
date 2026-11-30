//
//  InsightCardView.swift
//  SpendWise
//
//  One auto-generated insight, e.g. "Food is your top category this month (45%)."
//

import SwiftUI

struct InsightCardView: View {
    let insight: Insight

    private var tint: Color {
        switch insight.tone {
        case .highlight: return Theme.primary
        case .positive: return Theme.success
        case .negative: return Theme.danger
        case .neutral: return .secondary
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: insight.icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(insight.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(insight.message)
                    .font(.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}

struct InsightCardView_Previews: PreviewProvider {
    static var previews: some View {
        InsightCardView(insight: Insight(id: "1", icon: "fork.knife", tone: .highlight,
                                         title: "Top category",
                                         message: "Food is your top category this month (45%)."))
            .padding()
            .screenBackground()
    }
}
