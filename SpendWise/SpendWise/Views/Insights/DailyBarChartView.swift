//
//  DailyBarChartView.swift
//  SpendWise
//
//  Vertical bar chart (Swift Charts, iOS 16): spending on each day of the selected
//  month, with a dashed RuleMark line showing the daily average.
//

import SwiftUI
import Charts

struct DailyBarChartView: View {
    let dailyTotals: [DailyTotal]
    let average: Double

    var body: some View {
        Chart {
            ForEach(dailyTotals) { day in
                BarMark(
                    x: .value("Day", day.date, unit: .day),
                    y: .value("Spent", day.total)
                )
                .foregroundStyle(Theme.brandGradient)
                .cornerRadius(3)
            }

            // The daily average as a dashed horizontal line across the chart.
            if average > 0 {
                RuleMark(y: .value("Daily average", average))
                    .foregroundStyle(Theme.warning)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    .annotation(position: .top, alignment: .trailing) {
                        Text("avg \(Formatters.compactCurrency(average))")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Theme.warning)
                    }
            }
        }
        .chartXAxis {
            // A label every 7 days keeps the axis readable on small phones.
            AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.day())
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(Formatters.compactCurrency(amount))
                    }
                }
            }
        }
        .frame(height: 210)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily spending")
        .accessibilityValue("Daily average \(Formatters.wholeCurrency(average))")
    }
}
