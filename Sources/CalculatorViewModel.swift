import Foundation
import SwiftUI

enum ForceMode: String {
    case off
    case afterTwoOps
    case armedNextEquals
}

enum CalculatorMode: String, CaseIterable {
    case basic = "Basic"
    case scientific = "Scientific"
    case mathsNotes = "Maths Notes"
    case convert = "Convert"
}

struct HistoryEntry: Identifiable {
    let id = UUID()
    let expression: String
    let result: String
    let timestamp: Date = Date()
}

final class CalculatorViewModel: ObservableObject {
    @Published var displayText: String = "0"
    @Published var historyText: String = ""
    @Published var historyEntries: [HistoryEntry] = []
    @Published var activeOperator: String? = nil
    @Published var selectedMode: CalculatorMode = .basic
    @Published var forceMode: ForceMode = .off
    @Published var customTarget: String = "27120232"
    @Published var useLiveDateTime: Bool = true
    @Published var showingResult: Bool = false

    private var expression: String = ""
    private var opsCompleted: Int = 0
    private var isForcedResultActive: Bool = false

    var isClearAll: Bool {
        showingResult || (displayText == "0" && expression.isEmpty)
    }

    func tapDigit(_ digit: String) {
        if showingResult || isForcedResultActive {
            expression = ""
            historyText = ""
            showingResult = false
            isForcedResultActive = false
        }
        if expression == "0" {
            expression = digit
        } else {
            expression += digit
        }
        activeOperator = nil
        displayText = formatExpression(expression)
    }

    func tapDecimal() {
        if showingResult || isForcedResultActive {
            expression = "0."
            historyText = ""
            showingResult = false
            isForcedResultActive = false
            displayText = expression
            return
        }
        let lastNumber = expression.split(whereSeparator: { "+−×÷".contains($0) }).last ?? ""
        if lastNumber.contains(".") { return }
        if expression.isEmpty || isLastCharOperator() {
            expression += "0."
        } else {
            expression += "."
        }
        activeOperator = nil
        displayText = formatExpression(expression)
    }

    func backspace() {
        if showingResult || isForcedResultActive {
            reset()
            return
        }
        guard !expression.isEmpty else { return }
        expression.removeLast()
        if expression.isEmpty {
            displayText = "0"
            activeOperator = nil
        } else {
            displayText = formatExpression(expression)
            if let last = expression.last, "+−×÷".contains(last) {
                activeOperator = String(last)
            } else {
                activeOperator = nil
            }
        }
    }

    func tapOperator(_ op: String) {
        if showingResult || isForcedResultActive {
            expression = displayText.replacingOccurrences(of: ",", with: "")
            historyText = ""
            showingResult = false
            isForcedResultActive = false
        }
        if expression.isEmpty {
            expression = "0" + op
        } else if isLastCharOperator() {
            expression.removeLast()
            expression += op
        } else {
            expression += op
            opsCompleted += 1
        }
        activeOperator = op
        displayText = formatExpression(
