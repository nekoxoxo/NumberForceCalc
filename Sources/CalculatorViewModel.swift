import Foundation
import SwiftUI

enum ForceMode: String {
    case off
    case afterTwoOps
    case armedNextEquals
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
    @Published var forceMode: ForceMode = .off
    @Published var customTarget: String = "27120232"
    @Published var useLiveDateTime: Bool = true
    @Published var showingResult: Bool = false

    private var expression: String = ""
    private var opsCompleted: Int = 0
    private var isForcedResultActive: Bool = false

    var isClearAll: Bool {
        displayText == "0" && expression.isEmpty && !showingResult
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
        displayText = expression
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
        displayText = expression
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
            displayText = expression
            if let last = expression.last, "+−×÷".contains(last) {
                activeOperator = String(last)
            } else {
                activeOperator = nil
            }
        }
    }

    func tapOperator(_ op: String) {
        if showingResult || isForcedResultActive {
            expression = displayText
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
        displayText = expression
    }

    func tapEquals() {
        guard !expression.isEmpty else { return }

        var evalExpr = expression
        if let last = evalExpr.last, "+−×÷".contains(last) {
            evalExpr.removeLast()
        }

        historyText = evalExpr
        opsCompleted += 1

        let finalResult: String
        if shouldForceNow() {
            finalResult = resolveTargetNumber()
            isForcedResultActive = true
            forceMode = .off
        } else {
            let result = evaluate(evalExpr)
            finalResult = formatNumber(result)
            isForcedResultActive = false
        }

        displayText = finalResult
        historyEntries.insert(HistoryEntry(expression: evalExpr, result: finalResult), at: 0)
        activeOperator = nil
        showingResult = true
    }

    func clearHistory() {
        historyEntries.removeAll()
        historyText = ""
    }

    func reset() {
        if !isClearAll && !showingResult && !expression.isEmpty {
            expression = ""
            displayText = "0"
            activeOperator = nil
        } else {
            expression = ""
            displayText = "0"
            historyText = ""
            activeOperator = nil
            opsCompleted = 0
            showingResult = false
            isForcedResultActive = false
        }
    }

    func toggleSign() {
        guard !expression.isEmpty else { return }
        if expression.hasPrefix("-") {
            expression.removeFirst()
        } else {
            expression = "-" + expression
        }
        displayText = expression
    }

    func percent() {
        guard let value = Double(displayText) else { return }
        let res = value / 100.0
        displayText = formatNumber(res)
        expression = displayText
    }

    func armAfterTwoOps() {
        opsCompleted = 0
        forceMode = .afterTwoOps
    }

    func armNextEquals() {
        forceMode = .armedNextEquals
    }

    private func isLastCharOperator() -> Bool {
        guard let last = expression.last else { return false }
        return "+−×÷".contains(last)
    }

    private func shouldForceNow() -> Bool {
        switch forceMode {
        case .off: return false
        case .armedNextEquals: return true
        case .afterTwoOps: return opsCompleted >= 2
        }
    }

    private func resolveTargetNumber() -> String {
        guard useLiveDateTime else { return customTarget }
        let formatter = DateFormatter()
        formatter.dateFormat = "ddMMHHmm"
        return formatter.string(from: Date())
    }

    private func evaluate(_ raw: String) -> Double {
        let sanitized = raw
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: "−", with: "-")
        let exp = NSExpression(format: sanitized)
        return (exp.expressionValue(with: nil, context: nil) as? NSNumber)?.doubleValue ?? 0
    }

    private func formatNumber(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 && abs(value) < 1e12 {
            return String(Int64(value))
        }
        return String(value)
    }
}
