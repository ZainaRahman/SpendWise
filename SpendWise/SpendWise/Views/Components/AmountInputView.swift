//
//  AmountInputView.swift
//  SpendWise
//
//  A big amount field with the currency symbol in front and a decimal keypad.
//  Used by Add Expense, Edit Expense and the budget setting on Profile.
//

import SwiftUI

struct AmountInputView: View {
    var title = "Amount"

    /// @Binding: the amount text lives in the parent screen's @State;
    /// this reusable view edits it in place.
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
                    // iOS 16 style onChange (one parameter): clean up whatever was typed or pasted.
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

    /// Keeps only digits and ONE decimal point, with at most 2 decimals and 9 whole digits.
    /// "12a.5.67" → "12.56". Bengali digits (০-৯) from a Bangla keyboard become 0-9,
    /// and a "," decimal separator becomes ".", so Double() can always read the result.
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

struct AmountInputView_Previews: PreviewProvider {
    static var previews: some View {
        AmountInputView(amountText: .constant("1250.50"))
            .padding()
            .screenBackground()
    }
}
