import AppKit
import SwiftUI

struct VisualEffectBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var forceDark: Bool = false

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        if forceDark {
            view.appearance = NSAppearance(named: .darkAqua)
        }
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.appearance = forceDark ? NSAppearance(named: .darkAqua) : nil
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

private struct NotchGlassSurface<S: InsettableShape>: ViewModifier {
    let shape: S

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content
                .glassEffect(.regular.tint(Color.black.opacity(0.28)), in: shape)
                .overlay(
                    shape
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.32),
                                    Color.white.opacity(0.10),
                                    Color.white.opacity(0.22)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.75
                        )
                        .padding(.top, -1)
                )
        } else {
            content
                .background(
                    ZStack {
                        VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow, forceDark: true)
                        Color.black.opacity(0.42)
                    }
                    .clipShape(shape)
                )
                .overlay(
                    shape
                        .stroke(Color.white.opacity(0.20), lineWidth: 1)
                        .padding(.top, -1)
                )
        }
    }
}

struct PillBannerView: View {
    @ObservedObject var manager: BreakManager
    let notchTopInset: CGFloat

    private var notchShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 0,
            bottomLeadingRadius: 24,
            bottomTrailingRadius: 24,
            topTrailingRadius: 0,
            style: .continuous
        )
    }

    var body: some View {
        Group {
            switch manager.notificationStyle {
            case .compactPill:
                pillBody(isLarge: false)
            case .largePill:
                pillBody(isLarge: true)
            case .notch:
                notchBody
            }
        }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.14)) {
                manager.isHoveringBanner = hovering
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    // MARK: - Compact & Large Floating Pill
    @ViewBuilder
    private func pillBody(isLarge: Bool) -> some View {
        let width: CGFloat = isLarge ? 332 : 262
        let height: CGFloat = isLarge ? 66 : 50
        let ringSize: CGFloat = isLarge ? 38 : 30
        let ringLine: CGFloat = isLarge ? 3.0 : 2.5
        let titleSize: CGFloat = isLarge ? 15 : 12.5
        let subSize: CGFloat = isLarge ? 12 : 10.5
        let btnSize: CGFloat = isLarge ? 28 : 24
        let iconSize: CGFloat = isLarge ? 11.5 : 10

        HStack(spacing: isLarge ? 13 : 10) {
            statusRing(
                size: ringSize,
                lineWidth: ringLine,
                numberSize: isLarge ? 12.5 : 10,
                checkSize: isLarge ? 15 : 12,
                isDarkNotch: false
            )

            VStack(alignment: .leading, spacing: isLarge ? 2 : 1) {
                Text(manager.phase == .completed ? "Eyes refreshed!" : manager.currentPrompt)
                    .font(.system(size: titleSize, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(manager.breakSubtitle)
                    .font(.system(size: subSize, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .opacity(manager.isBreathingRoom ? (manager.breathPulse ? 0.35 : 1.0) : 1.0)
                    .animation(.easeInOut(duration: 0.45), value: manager.breathPulse)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if manager.phase == .onBreak {
                HStack(spacing: isLarge ? 7 : 5) {
                    Button(action: { manager.blinkBeepEnabled.toggle() }) {
                        Image(systemName: manager.blinkBeepEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            .font(.system(size: iconSize, weight: .semibold))
                            .foregroundStyle(manager.blinkBeepEnabled ? .primary : .secondary)
                            .frame(width: btnSize, height: btnSize)
                            .background(Color.primary.opacity(manager.isHoveringBanner ? 0.14 : 0.08))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help(manager.blinkBeepEnabled ? "Mute blink beeps" : "Enable blink beeps")

                    Button(action: { manager.skipBreak() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: iconSize - 0.5, weight: .bold))
                            .foregroundStyle(.secondary)
                            .frame(width: btnSize, height: btnSize)
                            .background(Color.primary.opacity(manager.isHoveringBanner ? 0.14 : 0.08))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Skip break")
                }
            }
        }
        .padding(.leading, isLarge ? 14 : 10)
        .padding(.trailing, isLarge ? 16 : 12)
        .frame(width: width, height: height)
        .modifier(SystemPillGlassSurface())
        .shadow(color: Color.black.opacity(0.18), radius: 16, x: 0, y: 8)
        .padding(.top, 24)
        .scaleEffect(
            x: manager.isBannerVisible ? 1.0 : 0.78,
            y: manager.isBannerVisible ? 1.0 : 0.50,
            anchor: .top
        )
        .offset(y: manager.isBannerVisible ? 0 : -42)
        .opacity(manager.isBannerVisible ? 1 : 0)
        .animation(
            manager.isBannerVisible
                ? .spring(response: 0.44, dampingFraction: 0.80)
                : .easeIn(duration: 0.24),
            value: manager.isBannerVisible
        )
    }

    // MARK: - Expanded Translucent Notch
    private var notchBody: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: notchTopInset)

            HStack(spacing: 12) {
                statusRing(
                    size: 34,
                    lineWidth: 3.0,
                    numberSize: 11,
                    checkSize: 14,
                    isDarkNotch: true
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(manager.phase == .completed ? "Eyes refreshed!" : manager.currentPrompt)
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(manager.breakSubtitle)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.76))
                        .opacity(manager.isBreathingRoom ? (manager.breathPulse ? 0.35 : 1.0) : 1.0)
                        .animation(.easeInOut(duration: 0.45), value: manager.breathPulse)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                if manager.phase == .onBreak {
                    HStack(spacing: 6) {
                        Button(action: { manager.blinkBeepEnabled.toggle() }) {
                            Image(systemName: manager.blinkBeepEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(manager.blinkBeepEnabled ? .white.opacity(0.92) : .white.opacity(0.45))
                                .frame(width: 24, height: 24)
                                .background(Color.white.opacity(manager.isHoveringBanner ? 0.24 : 0.14))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .help(manager.blinkBeepEnabled ? "Mute blink beeps" : "Enable blink beeps")

                        Button(action: { manager.skipBreak() }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))
                                .frame(width: 24, height: 24)
                                .background(Color.white.opacity(manager.isHoveringBanner ? 0.24 : 0.14))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .help("Skip break")
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 15)
        }
        .frame(width: 336)
        .modifier(NotchGlassSurface(shape: notchShape))
        .shadow(color: Color.black.opacity(0.32), radius: 16, x: 0, y: 10)
        .offset(y: manager.isBannerVisible ? 0 : -110)
        .opacity(manager.isBannerVisible ? 1 : 0)
        .animation(
            manager.isBannerVisible
                ? .spring(response: 0.42, dampingFraction: 0.82)
                : .easeIn(duration: 0.24),
            value: manager.isBannerVisible
        )
    }

    // MARK: - Shared Countdown Ring
    @ViewBuilder
    private func statusRing(
        size: CGFloat,
        lineWidth: CGFloat,
        numberSize: CGFloat,
        checkSize: CGFloat,
        isDarkNotch: Bool
    ) -> some View {
        ZStack {
            Circle()
                .stroke(
                    isDarkNotch ? Color.white.opacity(0.20) : Color.primary.opacity(0.14),
                    lineWidth: lineWidth
                )
                .frame(width: size, height: size)

            if manager.phase == .completed {
                Circle()
                    .fill(Color.green.opacity(isDarkNotch ? 0.24 : 0.18))
                    .frame(width: size, height: size)
                Image(systemName: "checkmark")
                    .font(.system(size: checkSize, weight: .bold))
                    .foregroundColor(.green)
            } else {
                Circle()
                    .trim(from: 0, to: CGFloat(manager.ringProgress))
                    .stroke(
                        isDarkNotch ? Color.cyan : Color.accentColor,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: size, height: size)
                    .animation(.linear(duration: 1.0), value: manager.ringProgress)

                Text("\(manager.breakSecondsRemaining)")
                    .font(.system(size: numberSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(isDarkNotch ? AnyShapeStyle(Color.white) : AnyShapeStyle(.primary))
            }
        }
    }
}
