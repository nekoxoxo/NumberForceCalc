import SwiftUI

struct ContentView: View {
    @StateObject private var vm = CalculatorViewModel()
    @State private var showSecretSettings = false

    private let rows: [[CalcButton]] = [
        [.backspace, .c, .percent, .op("÷")],
        [.digit("7"), .digit("8"), .digit("9"), .op("×")],
        [.digit("4"), .digit("5"), .digit("6"), .op("−")],
        [.digit("1"), .digit("2"), .digit("3"), .op("+")],
        [.plusMinus, .digit("0"), .decimal, .equals]
    ]

    var body: some View {
        GeometryReader { geo in
            // Tight iOS 18 spacing: 10pt between circles, 12pt side padding
            let spacing: CGFloat = 10
            let horizontalPadding: CGFloat = 12
            let buttonSize = (geo.size.width - (horizontalPadding * 2) - (spacing * 3)) / 4

            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: spacing) {
                    // Top Bar
                    HStack {
                        TopCircleIcon(systemName: "clock.arrow.circlepath", size: 40) {
                            // Hidden log/history placeholder
                        }
                        Spacer()
                        TopCircleIcon(systemName: "calculator", size: 40) {
                            showSecretSettings = true
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 4)

                    Spacer()

                    // Display (Large numbers & active operator)
                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Spacer()
                        Text(vm.displayText)
                            .font(.system(size: fontSize(for: vm.displayText), weight: .light))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.4)

                        if let op = vm.activeOperator {
                            Text(op)
                                .font(.system(size: 40, weight: .light))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 4)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 3) {
                        showSecretSettings = true
                    }

                    // Button Grid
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
        if text.count > 9 { return 62 }
        if text.count > 7 { return 78 }
        return 94
    }

    private func handle(_ button: CalcButton) {
        switch button {
        case .backspace: vm.backspace()
        case .c: vm.reset()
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
        case .c:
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
                .font(.system(size: 19, weight: .regular))
                .foregroundColor(.white.opacity(0.9))
                .frame(width: size, height: size)
                .background(Color(white: 0.15))
                .clipShape(Circle())
        }
    }
}

enum CalcButton: Identifiable {
    case backspace, c, plusMinus, percent, decimal, equals
    case digit(String)
    case op(String)

    var id: String {
        switch self {
        case .backspace: return "bksp"
        case .c: return "c"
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
                .font(.system(size: buttonSize * 0.36, weight: .regular))
        case .c:
            Text("C")
                .font(.system(size: buttonSize * 0.44, weight: .regular))
        case .plusMinus:
            Image(systemName: "plus.forwardslash.minus")
                .font(.system(size: buttonSize * 0.38, weight: .regular))
        case .percent:
            Text("%")
                .font(.system(size: buttonSize * 0.44, weight: .regular))
        case .decimal:
            Text(".")
                .font(.system(size: buttonSize * 0.48, weight: .medium))
        case .equals:
            Text("=")
                .font(.system(size: buttonSize * 0.48, weight: .regular))
        case .digit(let d):
            Text(d)
                .font(.system(size: buttonSize * 0.48, weight: .regular))
        case .op(let o):
            Text(o)
                .font(.system(size: buttonSize * 0.48, weight: .regular))
        }
    }

    private func backgroundColor(isHighlighted: Bool) -> Color {
        switch button {
        case .backspace, .c, .percent:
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
