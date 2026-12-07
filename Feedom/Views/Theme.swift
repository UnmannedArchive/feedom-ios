import SwiftUI

// MARK: - Background

/// Slowly drifting mesh gradient in the current mode's colors (Shuai's v0.2 "soft gradient" look).
struct MeshBackdrop: View {
    var mode: Mode?

    var body: some View {
        let c = mode?.mesh ?? Neutral.mesh
        let base = Neutral.base
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let dx = Float(sin(t * 0.35)) * 0.12
            let dy = Float(cos(t * 0.28)) * 0.10
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, 0.5], [0.5 + dx, 0.45 + dy], [1, 0.5],
                    [0, 1], [0.5, 1], [1, 1],
                ],
                colors: [
                    c[0], c[0].mix(with: c[1], by: 0.5), c[1],
                    c[0].mix(with: base, by: 0.4), base, c[1].mix(with: base, by: 0.5),
                    c[2], c[2].mix(with: base, by: 0.3), c[2],
                ],
                smoothsColors: true
            )
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.6), value: mode)
    }
}

// MARK: - Glass card

struct GlassCard<Content: View>: View {
    var padding: CGFloat = 22
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.white.opacity(0.55)))
                    .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .strokeBorder(.white.opacity(0.95), lineWidth: 1))
                    .shadow(color: Color(hex: 0x1F2950, opacity: 0.12), radius: 24, x: 0, y: 12)
            }
    }
}

// MARK: - Type

/// A system font that grows and shrinks with the iPhone's Text Size setting (Dynamic Type).
struct ScaledFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let weight: Font.Weight
    private let design: Font.Design

    init(size: CGFloat, weight: Font.Weight, design: Font.Design, relativeTo style: Font.TextStyle) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
        self.weight = weight
        self.design = design
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight, design: design))
    }
}

extension View {
    func scaledFont(_ size: CGFloat, _ weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        let style: Font.TextStyle = switch size {
        case ..<13: .caption
        case ..<15: .footnote
        case ..<17: .subheadline
        case ..<20: .body
        case ..<26: .title2
        case ..<34: .title
        default: .largeTitle
        }
        return modifier(ScaledFont(size: size, weight: weight, design: design, relativeTo: style))
    }
}

struct SectionLabel: View {
    var text: String
    var color: Color
    var body: some View {
        Text(text.uppercased())
            .scaledFont(12, .bold)
            .tracking(1.3)
            .foregroundStyle(color)
    }
}

// MARK: - Buttons

struct PillButtonStyle: ButtonStyle {
    enum Kind { case primary(Mode?), secondary, danger }
    var kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaledFont(17, .semibold)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(foreground)
            .background(background)
            .clipShape(Capsule())
            .overlay {
                if case .secondary = kind {
                    Capsule().strokeBorder(Neutral.ink.opacity(0.16), lineWidth: 1)
                }
            }
            .shadow(color: shadow.opacity(configuration.isPressed ? 0.15 : 0.35), radius: 14, x: 0, y: 8)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }

    private var foreground: Color {
        if case .secondary = kind { return Neutral.ink }
        return .white
    }

    @ViewBuilder private var background: some View {
        switch kind {
        case .primary(let mode):
            if let mode { mode.gradient } else {
                LinearGradient(colors: [Neutral.ink, Color(hex: 0x2A2F5E)], startPoint: .leading, endPoint: .trailing)
            }
        case .secondary:
            Color.white.opacity(0.85)
        case .danger:
            LinearGradient(colors: [Neutral.end, Neutral.endDark], startPoint: .leading, endPoint: .trailing)
        }
    }

    private var shadow: Color {
        switch kind {
        case .primary(let mode): mode?.accent ?? Neutral.ink
        case .secondary: .clear
        case .danger: Neutral.end
        }
    }
}

extension ButtonStyle where Self == PillButtonStyle {
    static func pill(_ kind: PillButtonStyle.Kind) -> PillButtonStyle { PillButtonStyle(kind: kind) }
}

// MARK: - Chips

struct Chip: View {
    var title: String
    var selected: Bool
    var mode: Mode
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .scaledFont(15, .semibold)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(minHeight: 40)
                .foregroundStyle(selected ? .white : Neutral.ink)
                .background {
                    if selected {
                        Capsule().fill(mode.gradient)
                            .shadow(color: mode.accent.opacity(0.4), radius: 8, y: 5)
                    } else {
                        Capsule().fill(.white.opacity(0.78))
                            .overlay(Capsule().strokeBorder(Neutral.ink.opacity(0.16), lineWidth: 1))
                    }
                }
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Wraps chips onto new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for (i, view) in subviews.enumerated() {
            let size = view.sizeThatFits(.unspecified)
            if !rows[rows.count - 1].indices.isEmpty, rows[rows.count - 1].width + spacing + size.width > width {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width += (row.indices.isEmpty ? 0 : spacing) + size.width
            row.height = max(row.height, size.height)
            row.indices.append(i)
            rows[rows.count - 1] = row
        }
        return rows
    }
}

// MARK: - Change list

struct ChangesList: View {
    var mode: Mode

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(mode.changes, id: \.self) { change in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: "checkmark")
                        .scaledFont(11, .heavy)
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(mode.gradient))
                        .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + 5 }
                    Text(change)
                        .scaledFont(16, .medium)
                        .foregroundStyle(Neutral.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white.opacity(0.72)))
    }
}

// MARK: - Mode icon badge

struct ModeBadge: View {
    var mode: Mode
    var size: CGFloat = 52

    var body: some View {
        Image(systemName: mode.symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous).fill(mode.gradient))
            .shadow(color: mode.accent.opacity(0.4), radius: 10, y: 6)
    }
}

/// Feedom mark: a feed with a slider, like the extension's toolbar icon.
struct FeedomMark: View {
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(LinearGradient(colors: [Neutral.accent, Neutral.accent2], startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(alignment: .leading, spacing: size * 0.1) {
                ForEach(0..<3) { row in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.45)).frame(width: size * 0.56, height: size * 0.075)
                        Circle().fill(.white)
                            .frame(width: size * 0.17, height: size * 0.17)
                            .offset(x: size * [0.32, 0.06, 0.22][row])
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .shadow(color: Neutral.accent2.opacity(0.4), radius: 8, y: 5)
    }
}

// MARK: - Toast

struct ToastView: View {
    var toast: Toast

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: toast.symbol)
                .scaledFont(18, .semibold)
                .foregroundStyle(toast.mode?.accent ?? Neutral.accent)
            Text(toast.text)
                .scaledFont(15, .medium)
                .foregroundStyle(Neutral.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.9), lineWidth: 1))
        .shadow(color: .black.opacity(0.15), radius: 18, y: 8)
        .padding(.horizontal, 20)
    }
}

struct ToastHost: ViewModifier {
    @Binding var toast: Toast?

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let toast {
                ToastView(toast: toast)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: toast.id) {
                        do { try await Task.sleep(for: .seconds(3.2)) } catch { return }
                        guard self.toast?.id == toast.id else { return }
                        withAnimation(.spring(response: 0.4)) { self.toast = nil }
                    }
                    .onTapGesture { withAnimation { self.toast = nil } }
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: toast)
    }
}

extension View {
    func toastHost(_ toast: Binding<Toast?>) -> some View { modifier(ToastHost(toast: toast)) }
}
