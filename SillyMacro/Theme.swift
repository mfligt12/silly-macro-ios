import SwiftUI

// Port of BeeMacro's Ui.java: same palette, same five themes, same card / pill / rail look.

extension Color {
    init(argb: UInt32) {
        self.init(.sRGB,
                  red: Double((argb >> 16) & 0xFF) / 255, green: Double((argb >> 8) & 0xFF) / 255,
                  blue: Double(argb & 0xFF) / 255, opacity: Double((argb >> 24) & 0xFF) / 255)
    }
}

/// Ui.apply(theme, accent): every colour the screens use.
struct Palette {
    var bg0, bg1, glass, glassHi, stroke, rail, txt, dim, faint, chip, gold, green, red, accent, accentLight, primary, onPrimary: Color
    var light = false, particles = false

    static let themes = ["default", "dark", "light", "red", "custom"]
    static let themeNames = ["Refined", "Dark", "Light", "Red Hive", "Custom accent"]
    static let accents: [UInt32] = [0xFF6E8BFF, 0xFF4FD1C5, 0xFFA78BFA, 0xFFF59E0B, 0xFFF472B6, 0xFF34D399, 0xFFE5484D, 0xFFE6E6E6]

    init(theme: String, accent custom: UInt32) {
        light = theme == "light"
        particles = ["default", "red", "custom"].contains(theme)
        if light {
            bg0 = Color(argb: 0xFFF4F4F6); bg1 = Color(argb: 0xFFFAFAFB); glass = .white; glassHi = Color(argb: 0xFFF0F0F3)
            stroke = Color(argb: 0x16000000); rail = .white
            txt = Color(argb: 0xFF111114); dim = Color(argb: 0xFF5F6068); faint = Color(argb: 0xFF9A9BA3); chip = Color(argb: 0x0F000000)
            gold = Color(argb: 0xFFB45309); green = Color(argb: 0xFF15803D); red = Color(argb: 0xFFDC2626)
            accent = Color(argb: 0xFF3B5BDB); accentLight = Color(argb: 0xFF5C7CFA)
            primary = Color(argb: 0xFF111114); onPrimary = .white
        } else {
            let black = theme == "dark"
            bg0 = Color(argb: black ? 0xFF000000 : 0xFF0A0A0C); bg1 = Color(argb: black ? 0xFF000000 : 0xFF101115)
            glass = Color(argb: black ? 0xFF0D0D0F : 0xF2141519); glassHi = Color(argb: black ? 0xFF161618 : 0xFF1C1D22)
            stroke = Color(argb: 0x17FFFFFF); rail = Color(argb: black ? 0xFF000000 : 0xFF0C0C0F)
            txt = Color(argb: 0xFFF2F2F3); dim = Color(argb: 0xFF9A9BA3); faint = Color(argb: 0xFF5E5F66); chip = Color(argb: 0x14FFFFFF)
            gold = Color(argb: 0xFFF5C451); green = Color(argb: 0xFF4ADE80); red = Color(argb: 0xFFF87171)
            let a: UInt32 = theme == "red" ? 0xFFE5484D : theme == "custom" && custom != 0 ? custom : black ? 0xFFC9CCD3 : 0xFF6E8BFF
            accent = Color(argb: a); accentLight = Color(argb: Palette.mix(a, 0xFFFFFFFF, 0.35))
            let accentButton = theme == "red" || theme == "custom"
            primary = accentButton ? accent : Color(argb: 0xFFF2F2F3)
            onPrimary = accentButton && Palette.lum(a) < 0.6 ? .white : Color(argb: 0xFF0A0A0C)
        }
    }
    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        func ch(_ s: UInt32) -> Double { Double((a >> s) & 0xFF) + (Double((b >> s) & 0xFF) - Double((a >> s) & 0xFF)) * t }
        return 0xFF00_0000 | UInt32(ch(16).rounded()) << 16 | UInt32(ch(8).rounded()) << 8 | UInt32(ch(0).rounded())
    }
    static func lum(_ c: UInt32) -> Double { (0.299 * Double((c >> 16) & 0xFF) + 0.587 * Double((c >> 8) & 0xFF) + 0.114 * Double(c & 0xFF)) / 255 }
}

private struct PaletteKey: EnvironmentKey { static let defaultValue = Palette(theme: "default", accent: 0) }
private struct MotionKey: EnvironmentKey { static let defaultValue = 2 }
private struct NoticeKey: EnvironmentKey { static let defaultValue: (String) -> Void = { _ in } }
extension EnvironmentValues {
    var pal: Palette { get { self[PaletteKey.self] } set { self[PaletteKey.self] = newValue } }
    /// 0 off, 1 reduced, 2 full (Settings -> Animations).
    var motion: Int { get { self[MotionKey.self] } set { self[MotionKey.self] = newValue } }
    /// Shows the "look-only build" toast for buttons that would do real work on Android.
    var notice: (String) -> Void { get { self[NoticeKey.self] } set { self[NoticeKey.self] = newValue } }
}

/// Ui.EASE_OUT (0.23, 1, 0.32, 1).
func easeOut(_ d: Double) -> Animation { .timingCurve(0.23, 1, 0.32, 1, duration: d) }

// MARK: - background: flat base, one soft accent light top-right, sparse faint particles (Ui.HoneyBackground)

struct HoneyBackground: View {
    @Environment(\.pal) var pal
    var body: some View {
        ZStack {
            LinearGradient(colors: [pal.bg1, pal.bg0], startPoint: .top, endPoint: .bottom)
            GeometryReader { g in
                RadialGradient(colors: [pal.accent.opacity(pal.light ? 0.06 : 0.09), .clear],
                               center: UnitPoint(x: 0.9, y: -0.05), startRadius: 0, endRadius: max(g.size.width, g.size.height) * 0.55)
            }
            if pal.particles {
                Canvas { cx, size in
                    var rng = SeededRandom(seed: 7)            // same pattern every time
                    let n = Int(size.width * size.height / 2600)
                    for _ in 0..<n {
                        let x = rng.next() * size.width, y = rng.next() * size.height * 0.7, s = 0.6 + rng.next() * 1.1
                        let white = Int(rng.next() * 4) == 0
                        let a = (0.05 + 0.16 * rng.next()) * (1 - y / (size.height * 0.7))
                        cx.fill(Path(ellipseIn: CGRect(x: x - s, y: y - s, width: 2 * s, height: 2 * s)),
                                with: .color((white ? Color.white : pal.accentLight).opacity(a)))
                    }
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct SeededRandom {
    var state: UInt64
    init(seed: UInt64) { state = seed &* 0x9E3779B97F4A7C15 | 1 }
    mutating func next() -> Double {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return Double(state % 1_000_000) / 1_000_000
    }
}

// MARK: - building blocks (MainActivity.card / button / kv / tile / toggle / stepper)

/// Hairline-bordered surface; tap the title to fold it away.
struct Card<Content: View>: View {
    @Environment(\.pal) var pal
    @Environment(\.motion) var motion
    let title: String
    @ViewBuilder var content: Content
    @State var folded = false
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { withAnimation(motion > 0 ? easeOut(0.2) : nil) { folded.toggle() } } label: {
                HStack {
                    Text(title).font(.system(size: 15, weight: .medium)).foregroundStyle(pal.txt)
                    Spacer()
                    Text("⌄").font(.system(size: 16)).foregroundStyle(pal.dim).rotationEffect(.degrees(folded ? -90 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.bottom, 2)
            if !folded { content }
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22).fill(pal.glass))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(pal.stroke, lineWidth: 1))
    }
}

enum PillKind { case primary, outline, quiet }

/// Pill buttons: primary = solid in the theme's button colour, outline = secondary, quiet = raised surface.
struct Pill: ButtonStyle {
    @Environment(\.pal) var pal
    @Environment(\.motion) var motion
    var kind: PillKind = .quiet
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14))
            .multilineTextAlignment(.center)
            .foregroundStyle(kind == .primary ? pal.onPrimary : pal.txt)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(
                Capsule().fill(kind == .primary ? pal.primary : kind == .quiet ? pal.glassHi : .clear)
                    .overlay(Capsule().stroke(kind == .outline ? pal.txt.opacity(0.28) : kind == .quiet ? pal.stroke : .clear, lineWidth: 1))
            )
            .scaleEffect(configuration.isPressed && motion > 0 ? 0.97 : 1)
            .animation(easeOut(configuration.isPressed ? 0.09 : 0.16), value: configuration.isPressed)
    }
}

/// A button that only shows the "look-only" toast.
struct DemoButton: View {
    @Environment(\.notice) var notice
    let title: String
    var kind: PillKind = .quiet
    var body: some View {
        Button(title) { notice(title) }.buttonStyle(Pill(kind: kind))
    }
}

struct KV: View {
    @Environment(\.pal) var pal
    let key: String, value: String
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(key).font(.system(size: 13)).foregroundStyle(pal.dim)
            Spacer(minLength: 8)
            Text(value).font(.system(size: 13, weight: .bold)).foregroundStyle(pal.txt).multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 3)
    }
}

struct Note: View {
    @Environment(\.pal) var pal
    let text: String
    var size: CGFloat = 11
    init(_ text: String, size: CGFloat = 11) { self.text = text; self.size = size }
    var body: some View { Text(text).font(.system(size: size)).foregroundStyle(pal.dim).fixedSize(horizontal: false, vertical: true) }
}

struct ToggleRow: View {
    @Environment(\.pal) var pal
    let label: String
    @State var on: Bool
    var body: some View {
        Toggle(isOn: $on) { Text(label).font(.system(size: 14)).foregroundStyle(pal.txt) }
            .tint(pal.accent)
            .padding(.vertical, 4)
    }
}

struct StepperRow: View {
    @Environment(\.pal) var pal
    let label: String
    @State var value: Double
    var step: Double = 1
    var range: ClosedRange<Double> = 0...999
    var format: (Double) -> String = { "\(Int($0))" }
    var body: some View {
        HStack(spacing: 8) {
            Text(label).font(.system(size: 13)).foregroundStyle(pal.txt).frame(maxWidth: .infinity, alignment: .leading)
            Button("−") { value = max(range.lowerBound, value - step) }.buttonStyle(Pill()).frame(width: 46)
            Text(format(value)).font(.system(size: 14, weight: .bold)).foregroundStyle(pal.txt).frame(minWidth: 56)
            Button("+") { value = min(range.upperBound, value + step) }.buttonStyle(Pill()).frame(width: 46)
        }
        .padding(.vertical, 2)
    }
}

struct Tile: View {
    @Environment(\.pal) var pal
    let value: String, label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 20, weight: .bold)).foregroundStyle(pal.txt).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.system(size: 11)).foregroundStyle(pal.dim)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(pal.glassHi))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(pal.stroke, lineWidth: 1))
    }
}

/// Backpack bar (Ui.Bar): track + accent fill.
struct Bar: View {
    @Environment(\.pal) var pal
    var value: Double
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(pal.chip)
                Capsule().fill(LinearGradient(colors: [pal.accent, pal.accentLight], startPoint: .leading, endPoint: .trailing))
                    .frame(width: g.size.width * min(1, max(0, value)))
            }
        }
        .frame(height: 8)
    }
}

/// Live dot (Ui.Pulse): a ring breathes out from it while running.
struct Pulse: View {
    @Environment(\.motion) var motion
    var color: Color
    var live: Bool
    @State var grow = false
    var body: some View {
        ZStack {
            if live && motion >= 2 {
                Circle().stroke(color.opacity(grow ? 0 : 0.6), lineWidth: 2).scaleEffect(grow ? 1.0 : 0.4)
                    .onAppear { withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) { grow = true } }
                    .onDisappear { grow = false }
            }
            Circle().fill(color).frame(width: 7, height: 7)
        }
        .frame(width: 18, height: 18)
    }
}

/// Line chart (Ui.Chart): filled area under a line, or bars.
struct Chart: View {
    @Environment(\.pal) var pal
    let values: [Double]
    var bars = false
    var body: some View {
        GeometryReader { g in
            let mx = max(values.max() ?? 1, 1), w = g.size.width, h = g.size.height
            let step = values.count > 1 ? w / CGFloat(values.count - 1) : w
            if bars {
                let bw = w / CGFloat(max(values.count, 1))
                ForEach(values.indices, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 4).fill(pal.accent.opacity(0.85))
                        .frame(width: bw * 0.6, height: h * values[i] / mx)
                        .position(x: bw * (CGFloat(i) + 0.5), y: h - h * values[i] / mx / 2)
                }
            } else {
                let pts = values.indices.map { CGPoint(x: CGFloat($0) * step, y: h - h * 0.9 * values[$0] / mx) }
                Path { p in p.move(to: CGPoint(x: 0, y: h)); pts.forEach { p.addLine(to: $0) }; p.addLine(to: CGPoint(x: w, y: h)) }
                    .fill(LinearGradient(colors: [pal.accent.opacity(0.28), .clear], startPoint: .top, endPoint: .bottom))
                Path { p in p.addLines(pts) }.stroke(pal.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
        }
    }
}

/// Two cards side by side on wide screens (iPad), stacked on phones (MainActivity.pair).
struct Pair<A: View, B: View>: View {
    @Environment(\.horizontalSizeClass) var size
    @ViewBuilder var a: A
    @ViewBuilder var b: B
    var body: some View {
        if size == .regular { HStack(alignment: .top, spacing: 12) { a; b } } else { a; b }
    }
}
