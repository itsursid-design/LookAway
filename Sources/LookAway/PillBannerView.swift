import AppKit
import SwiftUI

struct VisualEffectBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

private struct SystemPillGlassSurface: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content
                .glassEffect(.regular, in: Capsule())
        } else {
            content
                .background(
                    VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow)
                        .clipShape(Capsule())
                )
                .overlay(
                    Capsule()
                        .stroke(Color.primary.opacity(0.14), lineWidth: 0.75)
                )
        }
    }
}

struct PillBannerView: View {
    @ObservedObject var manager: BreakManager

    var body: some View {
        HStack(spacing: 10) {
            statusRing

            VStack(alignment: .leading, spacing: 1) {
                Text(manager.phase == .completed ? "Eyes refreshed!" : manager.currentPrompt)
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(manager.breakSubtitle)
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .opacity(manager.isBreathingRoom ? (manager.breathPulse ? 0.35 : 1.0) : 1.0)
                    .animation(.easeInOut(duration: 0.48), value: manager.breathPulse)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if manager.phase == .onBreak {
                HStack(spacing: 5) {
                    Button(action: { manager.blinkBeepEnabled.toggle() }) {
                        Image(systemName: manager.blinkBeepEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(manager.blinkBeepEnabled ? .primary : .secondary)
                            .frame(width: 24, height: 24)
                            .background(Color.primary.opacity(manager.isHoveringBanner ? 0.14 : 0.08))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help(manager.blinkBeepEnabled ? "Mute blink beeps" : "Enable blink beeps")

                    Button(action: { manager.skipBreak() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(.secondary)
                            .frame(width: 24, height: 24)
                            .background(Color.primary.opacity(manager.isHoveringBanner ? 0.14 : 0.08))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 12)
        .frame(width: 262, height: 50)
        .modifier(SystemPillGlassSurface())
        .shadow(color: Color.black.opacity(0.18), radius: 16, x: 0, y: 8)
        .padding(.top, 24)
        .scaleEffect(
            x: manager.isBannerVisible ? 1.0 : 0.72,
            y: manager.isBannerVisible ? 1.0 : 0.45,
            anchor: .top
        )
        .offset(y: manager.isBannerVisible ? 0 : -46)
        .opacity(manager.isBannerVisible ? 1 : 0)
        .animation(
            manager.isBannerVisible
                ? .spring(response: 0.48, dampingFraction: 0.78)
                : .easeInOut(duration: 0.30),
            value: manager.isBannerVisible
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                manager.isHoveringBanner = hovering
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private var statusRing: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.14), lineWidth: 2.5)
                .frame(width: 30, height: 30)

            if manager.phase == .completed {
                Circle()
                    .fill(Color.green.opacity(0.18))
                    .frame(width: 30, height: 30)
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.green)
            } else {
                Circle()
                    .trim(from: 0, to: CGFloat(manager.breakProgress))
                    .stroke(
                        Color.accentColor,
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 30, height: 30)
                    .animation(.linear(duration: 1.0), value: manager.breakProgress)

                Text("\(manager.breakSecondsRemaining)")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }
        }
    }
}
