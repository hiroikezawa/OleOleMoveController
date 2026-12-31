//
//  ButtonRowView.swift
//  OleOleMoveController
//
//  スライダーの下・右下XYパッドの上に並ぶボタン列。
//  タップ（指が触れた瞬間）で設定値の CC を送信する。設定はボタンの長押しで開く。
//

import SwiftUI

struct ButtonRow: View {
    let buttons: [ButtonModel]
    var height: CGFloat
    var spacing: CGFloat = 8

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(buttons) { button in
                CCButtonControl(model: button, height: height)
            }
        }
    }
}

/// ボタン1つ。押した瞬間に送信し、押下中は色が反転して光る。長押しで設定シート。
struct CCButtonControl: View {
    @Bindable var model: ButtonModel
    var height: CGFloat
    @State private var showSettings = false
    /// 反転表示中か。素早いタップでも見えるよう、離した後も最低 minFlash は残す
    @State private var isLit = false
    @State private var pressedAt = Date.distantPast
    @State private var fadeTask: Task<Void, Never>?

    /// 反転表示を残す最短時間
    private static let minFlash: TimeInterval = 0.15

    var body: some View {
        Text(model.name)
            .font(Theme.futura(16, weight: .bold))
            // 押すと反転：明るい青の面に黒文字
            .foregroundStyle(isLit ? Color.black : Theme.neon)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isLit ? Theme.neonBright : Theme.darkBack)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.white.opacity(isLit ? 0.9 : 0), lineWidth: 2)
            )
            .neon(isLit)
            .scaleEffect(model.isPressed ? 0.92 : 1)
            .contentShape(Rectangle())
            // 送信は押した瞬間（遅延なし）。設定は長押しで開く（ライブ中の誤操作を避ける）
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in pressDown() }
                    .onEnded { _ in pressUp() }
            )
            .onLongPressGesture(minimumDuration: 0.8) { showSettings = true }
            .sheet(isPresented: $showSettings) {
                ButtonSettingsView(model: model)
            }
            .accessibilityElement()
            .accessibilityLabel(model.name)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { model.send() }
    }

    /// 押した瞬間：即座に反転（アニメーションなし）して送信。
    private func pressDown() {
        guard !model.isPressed else { return }
        fadeTask?.cancel()
        pressedAt = Date()
        isLit = true
        withAnimation(.spring(duration: 0.12)) { model.press() }
    }

    /// 離したとき：最短表示時間を待ってから元の色にフェードで戻す。
    private func pressUp() {
        withAnimation(.spring(duration: 0.2)) { model.release() }
        let remaining = max(0, Self.minFlash - Date().timeIntervalSince(pressedAt))
        fadeTask?.cancel()
        fadeTask = Task {
            try? await Task.sleep(for: .seconds(remaining))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) { isLit = false }
        }
    }
}
