//
//  LightModeButton.swift
//  Retouch
//
//  Created by Gabriella Angelina Widjaja on 06/11/26.
//

import SwiftUI

struct LightModeButton: View {
    @Binding var mode: LightMode
    var onChange: ((LightMode) -> Void)?
    var nextMode: (LightMode) -> LightMode = { $0.next }

    var size: CGFloat = 46
    var axis: Axis = .vertical
    var onLiftDrag: ((CGSize) -> Void)?
    var onLiftEnd: ((CGSize) -> Void)?
    var moveActions: [(label: String, perform: () -> Void)] = []
    var boltEmphasis: ControlEmphasis = .normal
    var colorEmphasis: ControlEmphasis = .normal

    @State private var isLifted = false
    @State private var ignoresNextTap = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let liftDelay: Double = 0.3
    private let tapResetDelay: Duration = .milliseconds(150)
    private let inset: CGFloat = 4
    private var circleSize: CGFloat { size - inset * 2 }

    var body: some View {
        stack
        .accessibilityElement(children: .contain)
        .padding(.horizontal, axis == .vertical ? 6 : inset)
        .padding(.vertical, axis == .vertical ? inset : 6)
        .controlGlass()
        .frame(width: size, height: size, alignment: axis == .vertical ? .bottom : .leading)
        .scaleEffect(isLifted && !reduceMotion ? 1.12 : 1)
        .shadow(color: .black.opacity(isLifted ? 0.25 : 0), radius: 12, y: 6)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.3, dampingFraction: 0.7), value: isLifted)
        .sensoryFeedback(.impact(weight: .medium), trigger: isLifted) { _, lifted in lifted }
    }

    @ViewBuilder
    private var stack: some View {
        if axis == .vertical {
            VStack(spacing: 16) {
                colorIndicator
                flashButton.accessibilitySortPriority(1)
            }
        } else {
            HStack(spacing: 16) {
                flashButton.accessibilitySortPriority(1)
                colorIndicator
            }
        }
    }

    @ViewBuilder
    private var colorIndicator: some View {
        if let lightColor = mode.lightColor {
            indicator(for: lightColor)
                .transition(reduceMotion ? .opacity : .scale(scale: 0.5).combined(with: .opacity))
        }
    }

    private var liftGesture: some Gesture {
        LongPressGesture(minimumDuration: liftDelay)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            .onChanged { value in
                guard case .second(true, let drag) = value else { return }
                if !isLifted {
                    isLifted = true
                    ignoresNextTap = true
                    onLiftDrag?(.zero)
                }
                if let drag { onLiftDrag?(drag.translation) }
            }
            .onEnded { value in
                guard isLifted else { return }
                isLifted = false
                if case .second(true, let drag) = value { onLiftEnd?(drag?.translation ?? .zero) }
                Task { @MainActor in
                    try? await Task.sleep(for: tapResetDelay)
                    ignoresNextTap = false
                }
            }
    }

    private func indicator(for lightColor: LightColor) -> some View {
        Button { perform(changeColor) } label: {
            Circle()
                .fill(lightColor.color)
                .overlay(Circle().strokeBorder(Color.appMagenta, lineWidth: 2))
                .frame(width: circleSize, height: circleSize)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(liftGesture, including: onLiftDrag == nil ? .subviews : .all)
        .accessibilityLabel("Light color")
        .accessibilityInputLabels([Text("Light color"), Text("Color")])
        .accessibilityValue(lightColor.name)
        .accessibilityHint(colorEmphasis.guide ?? colorTarget?.lightColor.map { "Changes to \($0.name.lowercased())." } ?? "")
        .emphasis(colorEmphasis)
    }

    private var flashButton: some View {
        Button { perform(tap) } label: {
            Label("Light", systemImage: mode.isOn ? "bolt.fill" : "bolt.slash.fill")
                .labelStyle(.iconOnly)
                .font(.system(size: circleSize * 0.45, weight: .semibold))
                .foregroundStyle(mode.isOn ? Color.white : Color.appMagenta)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: circleSize, height: circleSize)
                .background(mode.isOn ? Color.appMagenta : Color.clear, in: Capsule())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(liftGesture, including: onLiftDrag == nil ? .subviews : .all)
        .sensoryFeedback(.impact(weight: .light), trigger: mode)
        .accessibilityInputLabels([Text("Light"), Text("Light button"), Text("Flash")])
        .accessibilityValue(mode.isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
        .accessibilityHint(boltEmphasis.guide ?? (mode.isOn ? "Turns the light off." : "Turns the light on."))
        .accessibilityActions {
            ForEach(moveActions.indices, id: \.self) { index in
                Button(moveActions[index].label, action: moveActions[index].perform)
            }
        }
        .emphasis(boltEmphasis)
    }

    private func perform(_ action: () -> Void) {
        guard !ignoresNextTap else {
            ignoresNextTap = false
            return
        }
        action()
    }

    private func tap() {
        set(mode.isOn ? .off : nextMode(.off))
    }

    private var colorTarget: LightMode? {
        guard let current = mode.lightColor else { return nil }
        let suggested = nextMode(mode)
        if suggested.isOn, suggested != mode { return suggested }
        let all = LightColor.allCases
        let index = all.firstIndex(of: current) ?? 0
        return .on(all[(index + 1) % all.count])
    }

    private func changeColor() {
        if let colorTarget { set(colorTarget) }
    }

    private func set(_ newMode: LightMode) {
        guard newMode != mode else { return }
        withAnimation(.snappy) { mode = newMode }
        onChange?(newMode)
    }
}

#Preview {
    struct Demo: View {
        @State private var mode: LightMode = .off
        var body: some View {
            HStack(alignment: .bottom) {
                LightModeButton(mode: $mode) { print("Mode:", $0.label) }
                Spacer()
            }
            .padding()
        }
    }
    return Demo()
}
