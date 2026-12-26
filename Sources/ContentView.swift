import SwiftUI

struct ContentView: View {
    @StateObject private var vm = CalculatorViewModel()
    @State private var showSecretSettings = false
    @State private var showHistory = false
    @State private var showModeMenu = false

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

            ZStack(alignment: .topTrailing) {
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
                            holdDuration: 2.0,
                            onTap: {
                                withAnimation(.easeOut(duration: 0.15)) {
                                    showModeMenu.toggle()
                                }
                            },
                            onLongPress: {
                                showModeMenu = false
                                showSecretSettings = true
                            }
                        )
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 4)

                    Spacer()

                    // Right-aligned display + history line
                    VStack(alignment: .trailing, spacing: 4) {
                        if !vm.historyText.isEmpty {
                            TrailingScrollText(
                                text: vm.historyText,
                                font: .system(size: 24, weight: .regular),
                                color: Color(white: 0.55)
                            )
                            .frame(height: 30)
                        }

                        TrailingScrollText(
                            text: vm.displayText,
                            font: .system(size: displayFontSize(for: vm.displayText), weight: .light),
                            color: .white
                        )
                        .frame(height: 92)
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 6)

                    ForEach(rows.indices, id: \.self) { rowIndex in
                        HStack(spacing: spacing) {
                            ForEach(rows[rowIndex]) { button in
                                CalcButtonView(
                                    button: button,
                                    clearLabel: vm.isClearAll ? "AC" : "C",
                                    activeOperator: vm.activeOperator,
                                    buttonSize: buttonSize
                                ) {
                                    showModeMenu = false
                                    handle(button)
                                }
                                .simultaneousGesture(
                                    LongPressGesture(minimumDuration: 2.0).onEnded { _ in
                                        showModeMenu = false
                                        handleLongPress(button)
                                    }
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, horizontalPadding)
                .padding(.bottom, 16)

                if showModeMenu {
                    ModeMenuPopover(selectedMode: $vm.selectedMode) {
                        showModeMenu = false
                    }
                    .padding(.top, 56)
                    .padding(.trailing, 16)
                    .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topTrailing)))
                }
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
        if text.count > 11 { return 54 }
        if text.count > 8 { return 68 }
        return 84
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

struct TrailingScrollText: View {
    let text: String
    let font: Font
    let color: Color

    var body: some View {
        GeometryReader { outer in
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        Spacer(minLength: 0)
                        Text(text)
                            .font(font)
                            .foregroundColor(color)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .id("trailingAnchor")
                    }
                    .frame(minWidth: outer.size.width, alignment: .trailing)
                }
                .onAppear {
                    proxy.scrollTo("trailingAnchor", anchor: .trailing)
                }
                .onChange(of: text) { _ in
                    proxy.scrollTo("trailingAnchor", anchor: .trailing)
                }
            }
        }
    }
}

struct ModeMenuPopover: View {
    @Binding var selectedMode: CalculatorMode
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            menuRow(mode: .basic, icon: "plus.forwardslash.minus")
            Divider().background(Color.white.opacity(0.12))
            menuRow(mode: .scientific, icon: "function")
            Divider().background(Color.white.opacity(0.12))
            menuRow(mode: .mathsNotes, icon: "pencil.and.scribble")
            Divider().background(Color.white.opacity(0.12))
            menuRow(mode: .convert, icon: "arrow.left.arrow.right")
        }
        .frame(width: 220)
        .background(Color(white: 0.17))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.5), radius: 20, y: 10)
    }

    private func menuRow(mode: CalculatorMode, icon: String) -> some View {
        Button {
            selectedMode = mode
            onDismiss()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: selectedMode == mode ? "checkmark" : "")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 16)
                Text(mode.rawValue)
                    .font(.system(size: 17))
                    .foregroundColor(.white)
                Spacer()
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.white.opacity(0.85))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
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
    var holdDuration: Double = 2.0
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
            LongPressGesture(minimumDuration: holdDuration).onEnded { _ in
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
