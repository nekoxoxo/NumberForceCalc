import SwiftUI

struct ContentView: View {
    @StateObject private var vm = CalculatorViewModel()
    @State private var showSecretSettings = false
    @State private var showHistory = false

    private let rows: [[CalcButton]] = [
        [.backspace, .clear, .percent, .op("÷")],
        [.digit("7"), .digit("8"), .digit("9"), .op("×")],
        [.digit("4"), .digit("5"), .digit("6"), .op("−")],
        [.digit("1"), .digit("2"), .digit("3"), .op("+")],
        [.plusMinus, .digit("0"), .decimal, .equals]
    ]

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 10
            let horizontalPadding: CGFloat = 12
            let buttonSize = (geo.size.width - (horizontalPadding * 2) - (spacing * 3)) / 4

            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: spacing) {
                    HStack {
                        TopCircleIcon(
                            systemName: "clock.arrow.circlepath",
                            size: 40,
                            onTap: { showHistory = true }
                        )
                        Spacer()
                        TopCircleIcon(
                            systemName: "rectangle.grid.2x2",
                            size: 40,
                            onTap: {},
                            onLongPress: {
                                showSecretSettings = true
                            }
                        )
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 4)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        if !vm.historyText.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                Text(vm.historyText)
                                    .font(.system(size: 24, weight: .regular))
                                    .foregroundColor(Color(white: 0.55))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        }

                        Text(vm.displayText)
                            .font(.system(size: displayFontSize(for: vm.displayText), weight: .light))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.45)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 6)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 3) {
                        showSecretSettings = true
                    }

                    ForEach(rows.indices, id: \.self) { rowIndex in
                        HStack(spacing: spacing) {
                            ForEach(rows[rowIndex]) { button in
                                CalcButtonView(
                                    button: button,
                                    clearLabel: vm.isClearAll ? "AC" : "C",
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
        .sheet(isPresented: $showHistory) {
            HistorySheetView(vm: vm)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showSecretSettings) {
            SecretSettingsView(vm: vm)
        }
    }

    private func displayFontSize(for text: String) -> CGFloat {
        if text.count > 11 { return 48 }
        if text.count > 8 { return 62 }
        return 78
    }

    private func handle(_ button: CalcButton) {
        switch button {
        case .backspace: vm.backspace()
        case .clear: vm.reset()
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
        case .clear:
            vm.armAfterTwoOps()
        case .plusMinus:
            vm.armNextEquals()
        default:
            break
        }
    }
}

struct HistorySheetView: View {
    @ObservedObject var vm: CalculatorViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                if vm.historyEntries.isEmpty {
                    Text("No history yet")
                        .foregroundColor(.secondary)
                } else {
                    Section("Today") {
                        ForEach(vm.historyEntries) { entry in
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(entry.expression)
                                    .font(.system(size: 16))
                                    .foregroundColor(.secondary)
                                Text(entry.result)
                                    .font(.system(size: 24, weight: .medium))
                            }
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.vertical, 4)
                            .onTapGesture {
                                vm.displayText = entry.result
                                vm.showingResult = true
                                dismiss()
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear") { vm.clearHistory() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct TopCircleIcon: View {
    let systemName: String
    let size: CGFloat
    var onTap: () -> Void = {}
    var onLongPress: (() -> Void)? = nil

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(white: 0.16))
                .frame(width: size, height: size)

            Image(systemName: systemName)
                .font(.system(size: 16, weight: .regular))
                .foregroundColor(.white.opacity(0.9))
        }
        .contentShape(Circle())
        .onTapGesture {
            onTap()
        }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.6).onEnded { _ in
                onLongPress?()
            }
        )
    }
}

enum CalcButton: Identifiable {
    case backspace, clear, plusMinus, percent, decimal, equals
    case digit(String)
    case op(String)

    var id: String {
        switch self {
        case .backspace: return "bksp"
        case .clear: return "clear"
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
    let clearLabel: String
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
        case .clear:
            Text(clearLabel)
                .font(.system(size: buttonSize * 0.42, weight: .regular))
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
        case .backspace, .clear, .percent:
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
