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
        displayText = formatExpression(expression)
    }

    func tapEquals() {
        guard !expression.isEmpty else { return }

        var evalExpr = expression
        while let last = evalExpr.last, "+−×÷".contains(last) {
            evalExpr.removeLast()
        }
        guard !evalExpr.isEmpty else { return }

        let formattedExpr = formatExpression(evalExpr)
        historyText = formattedExpr
        opsCompleted += 1

        let finalResult: String
        if shouldForceNow() {
            finalResult = formatNumberString(resolveTargetNumber())
            isForcedResultActive = true
            forceMode = .off
        } else if let value = evaluateTokenized(evalExpr) {
            finalResult = formatNumber(value)
            isForcedResultActive = false
        } else {
            finalResult = "Error"
            isForcedResultActive = false
        }

        displayText = finalResult
        if finalResult != "Error" {
            historyEntries.insert(HistoryEntry(expression: formattedExpr, result: finalResult), at: 0)
        }
        activeOperator = nil
        showingResult = true
    }

    func clearHistory() {
        historyEntries.removeAll()
        historyText = ""
    }

    func reset() {
        expression = ""
        displayText = "0"
        historyText = ""
        activeOperator = nil
        opsCompleted = 0
        showingResult = false
        isForcedResultActive = false
    }

    func toggleSign() {
        if showingResult {
            let cleaned = displayText.replacingOccurrences(of: ",", with: "")
            guard let val = Double(cleaned), val != 0 else { return }
            let flipped = -val
            displayText = formatNumber(flipped)
            expression = formatRawDouble(flipped)
            return
        }

        guard !expression.isEmpty else { return }
        var opIndex: String.Index? = nil
        for i in expression.indices.dropFirst() {
            if "+−×÷".contains(expression[i]) {
                opIndex = i
            }
        }

        if let idx = opIndex {
            let afterOp = expression.index(after: idx)
            let prefix = String(expression[..<afterOp])
            let tail = String(expression[afterOp...])
            if tail.hasPrefix("-") {
                expression = prefix + String(tail.dropFirst())
            } else {
                expression = prefix + "-" + tail
            }
        } else if expression.hasPrefix("-") {
            expression.removeFirst()
        } else {
            expression = "-" + expression
        }
        displayText = formatExpression(expression)
    }

    func percent() {
        let raw = Double(displayText.replacingOccurrences(of: ",", with: "")) ?? 0
        let res = raw / 100.0
        let formatted = formatNumber(res)
        displayText = formatted
        expression = formatRawDouble(res)
        showingResult = true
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

    private func evaluateTokenized(_ raw: String) -> Double? {
        enum Token {
            case number(Double)
            case op(Character)
        }

        var tokens: [Token] = []
        var buf = ""
        let chars = Array(raw)
        var i = 0

        while i < chars.count {
            let c = chars[i]
            let isUnaryMinus = (c == "−" || c == "-") && (
                tokens.isEmpty || {
                    if case .op = tokens.last { return true }
                    return false
                }()
            )

            if c.isNumber || c == "." || isUnaryMinus {
                buf.append(c == "−" ? "-" : c)
                i += 1
            } else if "+−×÷".contains(c) {
                if !buf.isEmpty {
                    guard let n = Double(buf) else { return nil }
                    tokens.append(.number(n))
                    buf = ""
                }
                tokens.append(.op(c))
                i += 1
            } else {
                return nil
            }
        }

        if !buf.isEmpty {
            guard let n = Double(buf) else { return nil }
            tokens.append(.number(n))
        }
        guard !tokens.isEmpty else { return nil }

        var reduced: [Token] = []
        var idx = 0
        while idx < tokens.count {
            if case .op(let sym) = tokens[idx], (sym == "×" || sym == "÷"),
               case .number(let lhs) = reduced.last,
               idx + 1 < tokens.count,
               case .number(let rhs) = tokens[idx + 1] {
                reduced.removeLast()
                if sym == "×" {
                    reduced.append(.number(lhs * rhs))
                } else {
                    if rhs == 0 { return nil }
                    reduced.append(.number(lhs / rhs))
                }
                idx += 2
            } else {
                reduced.append(tokens[idx])
                idx += 1
            }
        }

        guard case .number(var acc) = reduced.first else { return nil }
        idx = 1
        while idx + 1 < reduced.count {
            if case .op(let sym) = reduced[idx], case .number(let rhs) = reduced[idx + 1] {
                if sym == "+" { acc += rhs }
                else if sym == "−" || sym == "-" { acc -= rhs }
            }
            idx += 2
        }
        return acc.isFinite ? acc : nil
    }

    private func formatExpression(_ raw: String) -> String {
        var result = ""
        var currentToken = ""
        for ch in raw {
            if "+×÷".contains(ch) || (ch == "−" && !currentToken.isEmpty) {
                if !currentToken.isEmpty {
                    result += formatNumberString(currentToken)
                    currentToken = ""
                }
                result.append(ch)
            } else {
                currentToken.append(ch)
            }
        }
        if !currentToken.isEmpty {
            result += formatNumberString(currentToken)
        }
        return result.isEmpty ? "0" : result
    }

    private func formatNumberString(_ raw: String) -> String {
        if raw == "-" || raw == "−" { return "−" }
        let normalized = raw.replacingOccurrences(of: "−", with: "-")
        let parts = normalized.split(separator: ".", omittingEmptySubsequences: false)
        let intPart = String(parts.first ?? "")
        let sign = intPart.hasPrefix("-") ? "-" : ""
        let digits = sign.isEmpty ? intPart : String(intPart.dropFirst())

        let groupedDigits = groupDigits(digits)
        let displaySign = sign.isEmpty ? "" : "−"

        if parts.count > 1 {
            let fracPart = String(parts[1])
            return "\(displaySign)\(groupedDigits).\(fracPart)"
        }
        if normalized.hasSuffix(".") {
            return "\(displaySign)\(groupedDigits)."
        }
        return "\(displaySign)\(groupedDigits)"
    }

    private func groupDigits(_ digits: String) -> String {
        guard digits.count > 3 else { return digits }
        var chars = Array(digits)
        var result: [Character] = []
        var count = 0

        while let last = chars.popLast() {
            result.append(last)
            count += 1
            if !chars.isEmpty {
                if count == 3 || (count > 3 && (count - 3) % 2 == 0) {
                    result.append(",")
                }
            }
        }
        return String(result.reversed())
    }

    private func formatRawDouble(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 && abs(value) < 1e12 {
            return String(Int64(value))
        }
        return String(value)
    }

    private func formatNumber(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 8
        formatter.usesGroupingSeparator = true
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }
}
