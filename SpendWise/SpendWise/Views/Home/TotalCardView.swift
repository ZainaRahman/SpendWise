//
//  TotalCardView.swift
//  SpendWise
//
//  The gradient card at the top of Home: total spent this month,
//  all-time total and number of transactions.
//

import SwiftUI

struct TotalCardView: View {
    let monthTotal: Double
    let allTimeTotal: Double
    let transactionCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Spent this month", systemImage: "calendar")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text(Formatters.monthName(Date()))
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.18), in: Capsule())
            }

            Text(Formatters.currency(monthTotal))
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel("Spent this month: \(Formatters.currency(monthTotal))")

            Rectangle()
                .fill(.white.opacity(0.25))
                .frame(height: 1)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("All time")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                    Text(Formatters.currency(allTimeTotal))
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Transactions")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                    Text("\(transactionCount)")
                        .font(.headline)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(
            ZStack {
                Theme.brandGradient
                // Two soft circles for the "fintech card" look.
                Circle()
                    .fill(.white.opacity(0.12))
                    .frame(width: 200, height: 200)
                    .offset(x: 130, y: -80)
                Circle()
                    .fill(.white.opacity(0.07))
                    .frame(width: 150, height: 150)
                    .offset(x: -140, y: 90)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
        .shadow(color: Theme.primary.opacity(0.35), radius: 16, x: 0, y: 10)
    }
}

struct TotalCardView_Previews: PreviewProvider {
    static var previews: some View {
        TotalCardView(monthTotal: 12450, allTimeTotal: 86_300, transactionCount: 42)
            .padding()
    }
}
