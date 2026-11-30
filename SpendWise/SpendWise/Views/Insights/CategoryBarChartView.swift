//
//  CategoryBarChartView.swift
//  SpendWise
//
//  Horizontal bar chart (Swift Charts, iOS 16): spending per category for the
//  selected month. Each bar uses its category colour and shows the amount at its end.
//

import SwiftUI
import Charts

struct CategoryBarChartView: View {
    /// Largest first, so the biggest bar is at the top.
    let totals: [CategoryTotal]

    private var maxTotal: Double {
        totals.map(\.total).max() ?? 0
    }

    var body: some View {
        Chart(totals) { item in
            // Horizontal bar: the amount goes on x, the category name on y.
            BarMark(
                x: .value("Amount", item.total),
                y: .value("Category", item.category.name)
            )
            .foregroundStyle(item.category.color)
            .cornerRadius(6)
            .annotation(position: .trailing, alignment: .leading, spacing: 6) {
                Text(Formatters.currency(item.total))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        // Leave 40% extra room on the right so the amount labels never get cut off.
        .chartXScale(domain: 0...max(maxTotal * 1.4, 1))
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisValueLabel()
                    .font(.subheadline)
            }
        }
        .frame(height: CGFloat(max(totals.count, 1)) * 46)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Spending by category")
        .accessibilityValue(totals
            .map { "\($0.category.name) \(Formatters.currency($0.total))" }
            .joined(separator: ", "))
    }
}
