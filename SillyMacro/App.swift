import SwiftUI

// Silly Macro for iOS: a look-only shell of the Android app. No macro, no screen capture, no sign-in:
// every button that would do real work shows a toast instead.

@main
struct SillyMacroApp: App {
    var body: some Scene { WindowGroup { Root() } }
}

/// The pretend run behind Start / Pause / Stop, so the dashboard moves like the real one.
final class DemoRun: ObservableObject {
    @Published var started: Date?
    @Published var pausedAt: Date?
    var running: Bool { started != nil && pausedAt == nil }
    var state: String { started == nil ? "Idle" : pausedAt != nil ? "Paused" : "Running" }
    func elapsed(_ now: Date) -> TimeInterval { guard let s = started else { return 0 }; return (pausedAt ?? now).timeIntervalSince(s) }
    func start() { if started == nil { started = Date() } else { resume() } }
    func pause() { if running { pausedAt = Date() } }
    func resume() { if let p = pausedAt, let s = started { started = s.addingTimeInterval(Date().timeIntervalSince(p)); pausedAt = nil } }
    func stop() { started = nil; pausedAt = nil }
}

struct Root: View {
    @AppStorage("theme") var theme = "default"
    @AppStorage("accent") var accent = 0
    @AppStorage("motion") var motion = 2
    @AppStorage("signedIn") var signedIn = false
    @StateObject var run = DemoRun()
    @State var toast: String?

    var body: some View {
        let pal = Palette(theme: theme, accent: UInt32(truncatingIfNeeded: accent))
        ZStack(alignment: .bottom) {
            HoneyBackground()
            if signedIn || UserDefaults.standard.string(forKey: "screen") != nil { Shell() } else { Login() }
            if let t = toast {
                Text(t).font(.system(size: 13)).foregroundStyle(pal.txt).multilineTextAlignment(.center)
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(Capsule().fill(pal.glassHi)).overlay(Capsule().stroke(pal.stroke, lineWidth: 1))
                    .padding(.horizontal, 24).padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .environment(\.pal, pal)
        .environment(\.motion, motion)
        .environment(\.notice, show)
        .environmentObject(run)
        .preferredColorScheme(pal.light ? .light : .dark)
        .tint(pal.accent)
    }

    func show(_ what: String) {
        let text = "“\(what)” works in the Android app. This iPhone build is look-only."
        withAnimation(motion > 0 ? easeOut(0.25) : nil) { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            if toast == text { withAnimation(motion > 0 ? easeOut(0.2) : nil) { toast = nil } }
        }
    }
}

// MARK: - sign-in (MainActivity.buildLogin)

struct Login: View {
    @Environment(\.pal) var pal
    @AppStorage("signedIn") var signedIn = false
    @AppStorage("email") var savedEmail = ""
    @State var email = ""
    @State var password = ""
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image("Logo").resizable().frame(width: 96, height: 96).clipShape(RoundedRectangle(cornerRadius: 22)).padding(.top, 60)
                Text("Silly Macro").font(.system(size: 28, weight: .medium)).foregroundStyle(pal.txt)
                Text("Sign in").font(.system(size: 13)).foregroundStyle(pal.dim)
                Card(title: "Sign in") {
                    field("Email", text: $email, secure: false)
                    field("Password (6+ characters)", text: $password, secure: true)
                    Button("Sign in") { enter() }.buttonStyle(Pill(kind: .primary))
                    Button("Create account") { enter() }.buttonStyle(Pill(kind: .outline))
                    DemoButton(title: "Forgot password")
                    Note("Your password is only sent to the account server (Google Firebase), never stored on this device. (Look-only build: nothing is sent anywhere.)")
                }
            }
            .padding(14)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }
    func field(_ hint: String, text: Binding<String>, secure: Bool) -> some View {
        Group { if secure { SecureField(hint, text: text) } else { TextField(hint, text: text).keyboardType(.emailAddress).textInputAutocapitalization(.never) } }
            .font(.system(size: 15)).foregroundStyle(pal.txt)
            .padding(.horizontal, 14).frame(height: 48)
            .background(RoundedRectangle(cornerRadius: 14).fill(pal.chip))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(pal.stroke, lineWidth: 1))
    }
    func enter() { savedEmail = email.isEmpty ? "demo@sillymacro.app" : email; signedIn = true }
}

// MARK: - shell: rail + drawer + pages (MainActivity.buildRail / buildDrawer / show)

struct AppTab: Identifiable { let id, glyph, title, subtitle: String }
let tabs = [
    AppTab(id: "home", glyph: "🏠", title: "Home", subtitle: "Dashboard"),
    AppTab(id: "hive", glyph: "🍯", title: "Hive", subtitle: "Hive, conversion & balloon"),
    AppTab(id: "redhive", glyph: "🔴", title: "Red Hive", subtitle: "Red hive tokens, priorities & recognition"),
    AppTab(id: "music", glyph: "🎵", title: "Music", subtitle: "Background music & playlists"),
    AppTab(id: "stats", glyph: "📊", title: "Statistics", subtitle: "Honey & sessions"),
    AppTab(id: "settings", glyph: "⚙", title: "Settings", subtitle: "Overlay, overnight & key sender"),
]

struct Shell: View {
    @Environment(\.pal) var pal
    @Environment(\.motion) var motion
    @EnvironmentObject var run: DemoRun
    // `-screen hive` at launch skips sign-in and opens that page (the CI screenshots use it). Launch arguments land in
    // UserDefaults, so `-theme light` works the same way with no extra code.
    @State var current = UserDefaults.standard.string(forKey: "screen") ?? "home"
    @State var drawerOpen = false

    var body: some View {
        ZStack(alignment: .leading) {
            HStack(spacing: 0) {
                rail
                ZStack {
                    ForEach(tabs) { t in
                        if t.id == current {
                            Page(tab: t).transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 10)), removal: .opacity))
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if drawerOpen {
                Color.black.opacity(0.55).ignoresSafeArea().onTapGesture { setDrawer(false) }.transition(.opacity)
                drawer.transition(.move(edge: .leading))
            }
        }
    }

    func go(_ id: String) { withAnimation(motion > 0 ? easeOut(0.22) : nil) { current = id } }
    func setDrawer(_ open: Bool) {
        withAnimation(motion > 0 ? (open ? .timingCurve(0.32, 0.72, 0, 1, duration: 0.26) : easeOut(0.18)) : nil) { drawerOpen = open }
    }

    var rail: some View {
        VStack(spacing: 6) {
            railButton("☰") { setDrawer(true) }
            Rectangle().fill(pal.stroke).frame(width: 28, height: 1).padding(.vertical, 2)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 6) {
                    ForEach(tabs) { t in
                        railButton(t.glyph) { go(t.id) }
                            .background(RoundedRectangle(cornerRadius: 16).fill(t.id == current ? pal.accent.opacity(pal.light ? 0.14 : 0.20) : .clear))
                            .accessibilityLabel(t.title)
                    }
                }
            }
            Pulse(color: run.running ? pal.green : pal.faint, live: run.running).frame(width: 24, height: 24)
        }
        .padding(.vertical, 10)
        .frame(width: 64)
        .background(pal.rail.ignoresSafeArea())
    }
    func railButton(_ glyph: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(glyph).font(.system(size: 19)).foregroundStyle(pal.txt).frame(width: 48, height: 48).contentShape(Rectangle()) }
            .buttonStyle(.plain)
    }

    var drawer: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image("Logo").resizable().frame(width: 72, height: 72).clipShape(RoundedRectangle(cornerRadius: 16))
            Text("Silly Macro").font(.system(size: 22, weight: .bold)).foregroundStyle(pal.txt).padding(.top, 8)
            Text("Bee Swarm farming assistant").font(.system(size: 12)).foregroundStyle(pal.dim)
            Rectangle().fill(pal.stroke).frame(height: 1).padding(.top, 14).padding(.bottom, 8)
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(tabs) { t in
                        Button { go(t.id); setDrawer(false) } label: {
                            Text("\(t.glyph)    \(t.title)").font(.system(size: 15, weight: t.id == current ? .bold : .regular)).foregroundStyle(pal.txt)
                                .padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 14).fill(t.id == current ? pal.accent.opacity(pal.light ? 0.12 : 0.16) : .clear))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("v2 · iOS look-only build").font(.system(size: 11)).foregroundStyle(pal.faint)
        }
        .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 16)
        .frame(width: 250)
        .frame(maxHeight: .infinity)
        .background(pal.bg1.ignoresSafeArea())
        .overlay(alignment: .trailing) { Rectangle().fill(pal.stroke).frame(width: 1).ignoresSafeArea() }
    }
}

/// A scrolling page with its title (MainActivity.page).
struct Page: View {
    @Environment(\.pal) var pal
    let tab: AppTab
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(tab.title).font(.system(size: 28, weight: .medium)).kerning(-0.5).foregroundStyle(pal.txt)
                    Text(tab.subtitle).font(.system(size: 13)).foregroundStyle(pal.dim)
                }
                switch tab.id {
                case "home": HomeScreen()
                case "hive": HiveScreen()
                case "redhive": RedHiveScreen()
                case "music": MusicScreen()
                case "stats": StatsScreen()
                default: SettingsScreen()
                }
            }
            .padding(.horizontal, 14).padding(.top, 14).padding(.bottom, 96)
        }
    }
}
