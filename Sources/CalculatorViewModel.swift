import Foundation
import SwiftUI

enum ForceMode: String {
    case off
    case afterTwoOps
    case armedNextEquals
}

final class CalculatorViewModel: ObservableObject {
    @Published var displayText: String = "0"
    @Published var activeOperator: String? = nil
    @Published var forceMode: ForceMode = .off
    @Published var customTarget: String = "27120232"
    @Published var useLiveDateTime: Bool = true

    private var accumulator: Double? = nil
    private var pendingOp: String? = nil
    private var typingNewNumber: Bool = true
    private var opsCompleted: Int = 0
    private var isForcedResultActive: Bool = false
    private var history: [String] = []

    func tapDigit(_ digit: String) {
        if isForcedResultActive {
            reset()
        }
        if typingNewNumber || displayText == "0" {
            displayText = digit
            typingNewNumber = false
        } else if displayText.count < 12 {
            displayText += digit
        }
    }

    func tapDecimal() {
        if typingNewNumber {
            displayText = "0."
            typingNewNumber = false
        } else if !displayText.contains(".") {
            displayText += "."
        }
    }

    func backspace() {
        if isForcedResultActive {
            reset()
            return
        }
        if typingNewNumber { return }
        if displayText.count <= 1 || (displayText.count == 2 && displayText.hasPrefix("-")) {
            displayText = "0"
            typingNewNumber = true
        } else {
            displayText.removeLast()
        }
    }

    func tapOperator(_ op: String) {
        let value = Double(displayText) ?? 0
        if let currentAcc = accumulator, let currentOp = pendingOp, !typingNewNumber {
            let result = apply(currentOp, lhs: currentAcc, rhs: value)
            accumulator = result
            displayText = formatNumber(result)
            history.append("\(currentAcc) \(currentOp) \(value) = \(result)")
            opsCompleted += 1
        } else {
            accumulator = value
        }
        pendingOp = op
        activeOperator = op
        typingNewNumber = true
        isForcedResultActive = false
    }

    func tapEquals() {
        let value = Double(displayText) ?? 0
        if let currentAcc = accumulator, let currentOp = pendingOp {
            let result = apply(currentOp, lhs: currentAcc, rhs: value)
            history.append("\(currentAcc) \(currentOp) \(value) = \(result)")
            opsCompleted += 1
        }

        if shouldForceNow() {
            displayText = resolveTargetNumber()
            isForcedResultActive = true
            forceMode = .off
        } else if let currentAcc = accumulator, let currentOp = pendingOp {
            let result = apply(currentOp, lhs: currentAcc, rhs: value)
            displayText = formatNumber(result)
            isForcedResultActive = false
        }

        accumulator = nil
        pendingOp = nil
        activeOperator = nil
        typingNewNumber = true
    }

    func reset() {
        displayText = "0"
        accumulator = nil
        pendingOp = nil
        activeOperator = nil
        typingNewNumber = true
        opsCompleted = 0
        isForcedResultActive = false
        history.removeAll()
    }

    func toggleSign() {
        if displayText == "0" { return }
        if displayText.hasPrefix("-") {
            displayText.removeFirst()
        } else {
            displayText = "-" + displayText
        }
    }

    func percent() {
        let val = (Double(displayText) ?? 0) / 100.0
        displayText = formatNumber(val)
        typingNewNumber = true
    }

    func armAfterTwoOps() {
        opsCompleted = 0
        forceMode = .afterTwoOps
    }

    func armNextEquals() {
        forceMode = .armedNextEquals
    }

    private func shouldForceNow() -> Bool {
        switch forceMode {
        case .off:
            return false
        case .armedNextEquals:
            return true
        case .afterTwoOps:
            return opsCompleted >= 2
        }
    }

    private func resolveTargetNumber() -> String {
        guard useLiveDateTime else { return customTarget }
        let formatter = DateFormatter()
        formatter.dateFormat = "ddMMHHmm"
        return formatter.string(from: Date())
    }

    private func apply(_ op: String, lhs: Double, rhs: Double) -> Double {
        switch op {
        case "+": return lhs + rhs
        case "−": return lhs - rhs
        case "×": return lhs * rhs
        case "÷": return rhs == 0 ? 0 : lhs / rhs
        default: return rhs
        }
    }

    private func formatNumber(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 && abs(value) < 1e12 {
            return String(Int64(value))
        }
        return String(value)
    }
}
