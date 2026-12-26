import SwiftUI

struct ContentView: View {
    @StateObject private var vm = CalculatorViewModel()
    @State private var showSecretSettings = false

    private let rows: [[CalcButton]] = [
        [.ac, .plusMinus, .percent, .op("÷")],
        [.digit("7"), .digit("8"), .digit("9"), .op("×")],
        [.digit("4"), .digit("5"), .digit("6"), .op("−")],
        [.digit("1"), .digit("2"), .digit("3"), .op("+")],
        [.zero, .decimal, .equals]
    ]

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 14
            let horizontalPadding: CGFloat = 16
            let buttonSize = (geo.size.width - (horizontalPadding * 2) - (spacing * 3)) / 4

            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: spacing) {
                    Spacer()

                    HStack {
                        Spacer()
                        Text(vm.displayText)
                            .font(.system(size: fontSize(for: vm.displayText), weight: .light))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.4)
                            .padding(.horizontal, 8)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture(count: 3) {
                        showSecretSettings = true
                    }

                    ForEach(rows.indices, id: \.self) { rowIndex in
                        HStack(spacing: spacing) {
                            ForEach(rows[rowIndex]) { button in
                                CalcButtonView(
                                    button: button,
                                    activeOperator: vm.activeOperator,
                                    buttonSize: buttonSize,
                                    spacing: spacing
                                ) {
                                    handle(button)
                                }
                                .simultaneousGesture(
                                    LongPressGesture(minimumDuration: 0.6).onEnded { _ in
                                        handleLongPress(button)
                                    }
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, horizontalPadding)
                .padding(.bottom, 16)
            }
        }
        .sheet(isPresented: $showSecretSettings) {
            SecretSettingsView(vm: vm)
        }
    }

    private func fontSize(for text: String) -> CGFloat {
        if text.count > 9 { return 56 }
        if text.count > 7 { return 70 }
        return 88
    }

    private func handle(_ button: CalcButton) {
        switch button {
        case .ac: vm.reset()
        case .plusMinus: vm.toggleSign()
        case .percent: vm.percent()
        case .decimal: vm.tapDecimal()
        case .digit(let d): vm.tapDigit(d)
        case .op(let o): vm.tapOperator(o)
        case .equals: vm.tapEquals()
        case .zero: vm.tapDigit("0")
        }
    }

    private func handleLongPress(_ button: CalcButton) {
        switch button {
        case .ac:
            vm.armAfterTwoOps()
        case .plusMinus:
            vm.armNextEquals()
        default:
            break
        }
    }
}

enum CalcButton: Identifiable {
    case ac, plusMinus, percent, decimal, equals, zero
    case digit(String)
    case op(String)

    var id: String {
        switch self {
        case .ac: return "ac"
        case .plusMinus: return "pm"
        case .percent: return "pct"
        case .decimal: return "dec"
        case .equals: return "eq"
        case .zero: return "0"
        case .digit(let d): return "d_\(d)"
        case .op(let o): return "op_\(o)"
        }
    }

    var title: String {
        switch self {
        case .ac: return "AC"
        case .plusMinus: return "+/-"
        case .percent: return "%"
        case .decimal: return "."
        case .equals: return "="
        case .zero: return "0"
        case .digit(let d): return d
        case .op(let o): return o
        }
    }
}

struct CalcButtonView: View {
    let button: CalcButton
    let activeOperator: String?
    let buttonSize: CGFloat
    let spacing: CGFloat
    let action: () -> Void

    var body: some View {
        let isWide = button.id == "0"
        let width = isWide ? (buttonSize * 2 + spacing) : buttonSize
        let isHighlightedOp: Bool = {
            if case .op(let sym) = button { return activeOperator == sym }
            return false
        }()

        Button(action: action) {
            HStack {
                if isWide {
                    Text(button.title)
                        .padding(.leading, buttonSize * 0.36)
                    Spacer()
                } else {
                    Text(button.title)
                }
            }
            .font(.system(size: buttonSize * 0.42, weight: .medium))
            .foregroundColor(foregroundColor(isHighlighted: isHighlightedOp))
            .frame(width: width, height: buttonSize)
            .background(backgroundColor(isHighlighted: isHighlightedOp))
            .clipShape(Capsule())
        }
    }

    private func backgroundColor(isHighlighted: Bool) -> Color {
        switch button {
        case .ac, .plusMinus, .percent:
            return Color(white: 0.65)
        case .op, .equals:
            return isHighlighted ? .white : .orange
        default:
            return Color(white: 0.2)
        }
    }

    private func foregroundColor(isHighlighted: Bool) -> Color {
        switch button {
        case .ac, .plusMinus, .percent:
            return .black
        case .op, .equals:
            return isHighlighted ? .orange : .white
        default:
            return .white
        }
    }
}

struct SecretSettingsView: View {
    @ObservedObject var vm: CalculatorViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section("Force Trigger") {
                    Picker("Mode", selection: $vm.forceMode) {
                        Text("Off").tag(ForceMode.off)
                        Text("After 2 Operations").tag(ForceMode.afterTwoOps)
                        Text("Arm Next =").tag(ForceMode.armedNextEquals)
                    }
                }
                Section("Target Output") {
                    Toggle("Use Live Date + Time (DDMMHHmm)", isOn: $vm.useLiveDateTime)
                    TextField("Custom Number", text: $vm.customTarget)
                        .keyboardType(.numberPad)
                }
            }
            .navigationTitle("Force Setup")
            .toolbar {
                Button("Done") { dismiss() }
            }
        }
    }
}
