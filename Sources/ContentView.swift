import SwiftUI

struct ContentView: View {
    @StateObject private var vm = CalculatorViewModel()
    @State private var showSecretSettings = false

    private let rows: [[CalcButton]] = [
        [.backspace, .ac, .percent, .op("÷")],
        [.digit("7"), .digit("8"), .digit("9"), .op("×")],
        [.digit("4"), .digit("5"), .digit("6"), .op("−")],
        [.digit("1"), .digit("2"), .digit("3"), .op("+")],
        [.plusMinus, .digit("0"), .decimal, .equals]
    ]

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 14
            let horizontalPadding: CGFloat = 16
            let buttonSize = (geo.size.width - (horizontalPadding * 2) - (spacing * 3)) / 4

            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: spacing) {
                    // Top subtle icons matching iOS 18+ Calculator
                    HStack {
                        TopCircleIcon(systemName: "clock.arrow.circlepath", size: 44) {
                            // Optional: keep for realism or wire a secret check
                        }
                        Spacer()
                        TopCircleIcon(systemName: "rectangle.grid.2x2", size: 44) {
                            showSecretSettings = true
                        }
                    }
                    .padding(.top, 4)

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
                                    buttonSize: buttonSize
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
        case .backspace: vm.backspace()
        case .ac: vm.reset()
        case .plusMinus: vm.toggleSign()
        case .percent: vm.percent()
        case .decimal: vm.tapDecimal()
        case .digit(let d): vm.tapDigit(d)
        case .op(let o): vm.tapOperator(o)
        case .equals: vm.tapEquals()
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

struct TopCircleIcon: View {
    let systemName: String
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.white.opacity(0.9))
                .frame(width: size, height: size)
                .background(Color(white: 0.16))
                .clipShape(Circle())
        }
    }
}

enum CalcButton: Identifiable {
    case backspace, ac, plusMinus, percent, decimal, equals
    case digit(String)
    case op(String)

    var id: String {
        switch self {
        case .backspace: return "bksp"
        case .ac: return "ac"
        case .plusMinus: return "pm"
        case .percent: return "pct"
        case .decimal: return "dec"
        case .equals: return "eq"
        case .digit(let d): return "d_\(d)"
        case .op(let o): return "op_\(o)"
        }
    }
}

struct CalcButtonView: View {
    let button: CalcButton
    let activeOperator: String?
    let buttonSize: CGFloat
    let action: () -> Void

    var body: some View {
        let isHighlightedOp: Bool = {
            if case .op(let sym) = button { return activeOperator == sym }
            return false
        }()

        Button(action: action) {
            content
                .foregroundColor(foregroundColor(isHighlighted: isHighlightedOp))
                .frame(width: buttonSize, height: buttonSize)
                .background(backgroundColor(isHighlighted: isHighlightedOp))
                .clipShape(Circle())
        }
    }

    @ViewBuilder
    private var content: some View {
        switch button {
        case .backspace:
            Image(systemName: "delete.left")
                .font(.system(size: buttonSize * 0.34, weight: .regular))
        case .ac:
            Text("AC")
                .font(.system(size: buttonSize * 0.34, weight: .medium))
        case .plusMinus:
            Image(systemName: "plus.forwardslash.minus")
                .font(.system(size: buttonSize * 0.34, weight: .regular))
        case .percent:
            Text("%")
                .font(.system(size: buttonSize * 0.38, weight: .medium))
        case .decimal:
            Text(".")
                .font(.system(size: buttonSize * 0.44, weight: .medium))
        case .equals:
            Text("=")
                .font(.system(size: buttonSize * 0.44, weight: .medium))
        case .digit(let d):
            Text(d)
                .font(.system(size: buttonSize * 0.42, weight: .regular))
        case .op(let o):
            Text(o)
                .font(.system(size: buttonSize * 0.44, weight: .regular))
        }
    }

    private func backgroundColor(isHighlighted: Bool) -> Color {
        switch button {
        case .backspace, .ac, .percent:
            return Color(white: 0.28)
        case .op, .equals:
            return isHighlighted ? .white : .orange
        default:
            return Color(white: 0.16)
        }
    }

    private func foregroundColor(isHighlighted: Bool) -> Color {
        switch button {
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
