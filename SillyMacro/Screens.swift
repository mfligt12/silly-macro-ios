import SwiftUI

// The pages, laid out like MainActivity.buildHome / buildHive / buildRedHive / buildMusic / buildStats / buildSettings.
// All values are demo data.

func clock(_ t: TimeInterval) -> String {
    let s = Int(t)
    return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
}

// MARK: - Home

struct HomeScreen: View {
    @Environment(\.pal) var pal
    @Environment(\.notice) var notice
    @EnvironmentObject var run: DemoRun

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let t = run.elapsed(ctx.date)
            VStack(spacing: 12) {
                hero
                control
                Pair { status(t) } b: { buffs }
                Card(title: "AI decision") {
                    Text(run.started == nil ? "Waiting for Start." :
                            "Farming Pine Tree with Snake. Backpack \(Int(bag(t) * 100))% full: converting at 95%.\nNo tokens chased (AI token gathering is coming in a later update).")
                        .font(.system(size: 13)).foregroundStyle(pal.txt).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                }
                setup
            }
        }
    }

    /// Pretend backpack: fills over 4 minutes, empties at the hive.
    func bag(_ t: TimeInterval) -> Double { t == 0 ? 0 : (t.truncatingRemainder(dividingBy: 240)) / 240 }

    var hero: some View {
        HStack(spacing: 12) {
            Image("Logo").resizable().frame(width: 58, height: 58).clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 2) {
                Text("Silly Macro").font(.system(size: 20, weight: .bold)).foregroundStyle(pal.txt)
                Text("Blue hive · Pine Tree").font(.system(size: 13)).foregroundStyle(pal.dim)
            }
            Spacer()
            HStack(spacing: 4) {
                Pulse(color: run.running ? pal.green : run.started != nil ? pal.gold : pal.faint, live: run.running)
                Text(run.state).font(.system(size: 12)).foregroundStyle(pal.txt)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 24).fill(pal.glassHi))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(pal.stroke, lineWidth: 1))
    }

    var control: some View {
        Card(title: "Control") {
            Button { run.start() } label: {
                Text(run.running ? "●  Running" : "▶  Start").font(.system(size: 19, weight: .medium))
                    .foregroundStyle(pal.onPrimary).frame(maxWidth: .infinity, minHeight: 64)
                    .background(Capsule().fill(pal.primary))
            }
            .buttonStyle(Press())
            .padding(6)
            HStack(spacing: 6) {
                Button("Pause") { run.pause() }.buttonStyle(Pill())
                Button("Resume") { run.resume() }.buttonStyle(Pill())
                Button("Stop") { run.stop() }.buttonStyle(Pill())
            }
            .lineLimit(1)
            Note("Start opens Roblox and begins after a few seconds. The floating panel in the game has the same controls and the emergency stop. (Here it only animates the dashboard.)")
        }
    }

    func status(_ t: TimeInterval) -> some View {
        Card(title: "Farming status") {
            let on = run.started != nil
            KV(key: "📍 Field", value: "Pine Tree")
            KV(key: "🧩 Pattern", value: "Snake")
            KV(key: "🐝 Doing", value: !on ? "—" : run.running ? (bag(t) > 0.95 ? "Converting" : "Gathering") : "Paused")
            KV(key: "🎒 Backpack", value: on ? "\(Int(bag(t) * 100))%" : "—")
            Bar(value: bag(t)).padding(.top, 2).padding(.bottom, 8)
            KV(key: "🍯 Hive", value: "Slot 3")
            KV(key: "🔁 Loops", value: on ? "\(Int(t / 240))" : "—")
            KV(key: "📈 Honey rate", value: on ? "1.24M / h" : "—")
            Text(clock(t)).font(.system(size: 34, weight: .light)).monospacedDigit().foregroundStyle(pal.txt).frame(maxWidth: .infinity)
            Text("session time").font(.system(size: 11)).foregroundStyle(pal.dim).frame(maxWidth: .infinity)
        }
    }

    var buffs: some View {
        Card(title: "Active buffs") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(["🎯 Precision ×3", "🔥 Inferno", "🫐 Blue Boost ×5", "🍯 Haste ×2"], id: \.self) { b in
                        Text(b).font(.system(size: 12)).foregroundStyle(pal.txt).padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Capsule().fill(pal.chip))
                    }
                }
            }
            Note("Read from the buff row while screen capture runs.")
        }
    }

    var setup: some View {
        Card(title: "Setup & ready check") {
            Text("⚠️ Silly Macro is off (Accessibility)\n⚠️ Keyboard + mouse not running\n⚠️ Screen capture not allowed\n✅ Hive slot 3 confirmed\n✅ Private server link saved")
                .font(.system(size: 13)).foregroundStyle(pal.txt).lineSpacing(4)
            DemoButton(title: "1 · Turn on Silly Macro (Accessibility → Silly Macro → On)", kind: .primary)
            DemoButton(title: "2 · Get Shizuku (it runs the keyboard + mouse)", kind: .primary)
            DemoButton(title: "3 · Allow screen capture (pick \"Entire screen\")", kind: .primary)
            DemoButton(title: "4 · Pick your hive slot (Hive tab)", kind: .primary)
            DemoButton(title: "5 · Open Bee Swarm (your private server)", kind: .outline)
            Note("6 · In the game, hold your phone sideways and press ▶ Start on the floating panel. The app reads your screen by itself.", size: 12)
        }
    }
}

/// Press feedback for custom buttons: quick scale dip.
struct Press: ButtonStyle {
    @Environment(\.motion) var motion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed && motion > 0 ? 0.97 : 1)
            .animation(easeOut(configuration.isPressed ? 0.09 : 0.16), value: configuration.isPressed)
    }
}

// MARK: - Hive

struct HiveScreen: View {
    @Environment(\.pal) var pal
    @State var slot = 3
    @State var confirmed = true
    @State var sprinkler = 0
    @State var balloon = 0
    let sprinklers = ["Basic", "Silver", "Golden", "Diamond", "Supreme"]
    let balloonModes = ["Never", "Always", "Every"]

    var body: some View {
        VStack(spacing: 12) {
            Card(title: "Your hive") {
                Text("Hive slot \(slot)" + (confirmed ? " ✓ confirmed" : " (not confirmed)"))
                    .font(.system(size: 15, weight: .bold)).foregroundStyle(confirmed ? pal.green : pal.gold)
                Note("Respawning always returns you to the hive you own, and the app checks the hive prompt each time. The slot number only sets the walk distance to the ramp. Slot 3 is the hive straight ahead of spawn.", size: 12)
                HStack(spacing: 6) {
                    Button("−") { slot = max(1, slot - 1); confirmed = false }.buttonStyle(Pill()).frame(width: 72)
                    Button("+") { slot = min(6, slot + 1); confirmed = false }.buttonStyle(Pill()).frame(width: 72)
                    Button("Confirm slot") { confirmed = true }.buttonStyle(Pill(kind: .primary))
                }
                ToggleRow(label: "If this hive is taken, use the nearest free one (3 first)", on: true)
                StepperRow(label: "Time in the field before converting", value: 12, range: 1...60, format: { "\(Int($0)) min" })
                StepperRow(label: "No-HUD mode: converting time at the hive", value: 120, step: 15, range: 30...900, format: { "\(Int($0)) s" })
                StepperRow(label: "Your move speed (Bee Swarm stats)", value: 29.9, step: 0.05, range: 10...80, format: { String(format: "%.2f", $0) })
                DemoButton(title: "Type your move speed")
            }
            Card(title: "Sprinkler") {
                Button("Sprinkler: \(sprinklers[sprinkler])") { sprinkler = (sprinkler + 1) % sprinklers.count }.buttonStyle(Pill())
                StepperRow(label: "Sprinkler hotbar slot (key)", value: 1, range: 1...7)
            }
            Card(title: "Getting to the field") {
                ToggleRow(label: "Use the Red Cannon (faster; walks if the glide misses)", on: true)
                ToggleRow(label: "Cannon back to the hive too (Pine Tree, Stump; walks elsewhere)", on: false)
                Note("Natro's cannon paths for 12 fields: walk up the ramp to the Red Cannon, launch and glide. The landing is checked; a missed glide walks for the rest of the run. Dandelion, Sunflower, Mushroom, Pepper and Coconut always walk.")
            }
            Card(title: "Conversion") {
                ToggleRow(label: "Automatic conversion", on: true)
                ToggleRow(label: "Automatic return to field", on: true)
                ToggleRow(label: "Return to hive by cannon + glider (off = respawn)", on: false)
                Button("Convert hive balloon: \(balloonModes[balloon])") { balloon = (balloon + 1) % balloonModes.count }.buttonStyle(Pill())
                StepperRow(label: "Balloon: every", value: 30, step: 5, range: 5...120, format: { "\(Int($0)) min" })
            }
            Card(title: "Mondo Chick") {
                ToggleRow(label: "Mondo buff: stand by Mountain Top in minutes 0-13 of each hour", on: false)
                StepperRow(label: "Mondo buff wait", value: 60, step: 10, range: 10...300, format: { "\(Int($0)) s" })
            }
        }
    }
}

// MARK: - Red Hive

struct RedHiveScreen: View {
    @Environment(\.pal) var pal
    @State var red = false
    @State var field = 0
    let blueFields = ["Pine Tree", "Blue Flower", "Bamboo", "Stump"]
    let redFields = ["Rose", "Strawberry", "Mushroom", "Pepper"]

    var body: some View {
        VStack(spacing: 12) {
            Card(title: "Hive type") {
                HStack(spacing: 6) {
                    Button("🔵 Blue hive") { red = false; field = 0 }.buttonStyle(Pill(kind: red ? .quiet : .primary))
                    Button("🔴 Red hive") { red = true; field = 0 }.buttonStyle(Pill(kind: red ? .primary : .quiet))
                }
            }
            Card(title: "Field") {
                let fields = red ? redFields : blueFields
                Button("📍 \(fields[field])") { field = (field + 1) % fields.count }.buttonStyle(Pill())
                Note("Changing the field also sets Natro's pattern for it (Sequences tab to change it).")
            }
            Card(title: "AI token gathering") {
                Text("Coming in a later update").font(.system(size: 15, weight: .bold)).foregroundStyle(pal.gold)
                Note("Token walking stays off in this version.")
            }
            Card(title: "Ability tokens to go for") {
                KV(key: "🔥 Flames", value: "Inferno, Flame Fuel")
                KV(key: "🎯 Marks", value: "Pollen, Honey and Precise marks, Mark Surge, Target Practice")
                KV(key: "🔴 Red", value: "Red Boost, Rage, Red Bomb Sync, Red Pulse")
            }
            Card(title: "Recognition & performance") {
                DemoButton(title: "Review detected tokens (teach it what they are)")
                Note("What the AI really does, on the phone, no internet and no big model: it compares small screen patches with the token pictures and confirms a token over several frames before walking to it.")
            }
        }
    }
}

// MARK: - Music

struct MusicScreen: View {
    @Environment(\.pal) var pal
    @Environment(\.motion) var motion
    @State var playing = false
    @State var track = 0
    @State var volume = 0.7
    @State var repeatMode = 0
    let tracks = ["Clover Morning", "Honey Drift", "Night Shift Bees", "Pollen Lo-fi", "Sunflower Sway"]
    let repeats = ["Repeat all", "Repeat one", "No repeat"]

    var body: some View {
        VStack(spacing: 12) {
            Card(title: "Now playing") {
                Text(tracks[track]).font(.system(size: 20, weight: .medium)).foregroundStyle(pal.txt)
                Text(playing ? "Built-in track · playing" : "Built-in track · paused").font(.system(size: 12)).foregroundStyle(pal.dim)
                HStack(spacing: 6) {
                    Button("⏮︎") { track = (track + tracks.count - 1) % tracks.count }.buttonStyle(Pill())
                    Button(playing ? "⏸︎" : "▶︎") { playing.toggle() }.buttonStyle(Pill(kind: .primary))
                    Button("⏭︎") { track = (track + 1) % tracks.count }.buttonStyle(Pill())
                }
                HStack { Text("🔊"); Slider(value: $volume) }
                Button(repeats[repeatMode]) { repeatMode = (repeatMode + 1) % repeats.count }.buttonStyle(Pill())
                ToggleRow(label: "Keep playing during macro runs", on: true)
            }
            Card(title: "Playlists") {
                ForEach(["Built-in tracks", "Grinding"], id: \.self) { p in
                    KV(key: "🎵 \(p)", value: p == "Grinding" ? "3 tracks" : "\(tracks.count) tracks")
                }
                DemoButton(title: "New playlist", kind: .outline)
            }
            Card(title: "Tracks") {
                ForEach(tracks.indices, id: \.self) { i in
                    Button { track = i; playing = true } label: {
                        HStack {
                            Text(i == track ? "♪" : "\(i + 1)").frame(width: 22).foregroundStyle(i == track ? pal.accent : pal.faint)
                            Text(tracks[i]).foregroundStyle(pal.txt)
                            Spacer()
                        }
                        .font(.system(size: 14)).padding(.vertical, 6).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                DemoButton(title: "Import audio files…")
                DemoButton(title: "Add a built-in track…")
            }
        }
    }
}

// MARK: - Statistics

struct StatsScreen: View {
    @Environment(\.pal) var pal
    let honey: [Double] = [12, 18, 9, 25, 31, 22, 40, 36, 44, 51, 38, 57]
    let rate: [Double] = [0.8, 1.1, 0.9, 1.3, 1.2, 1.5, 1.4]
    var body: some View {
        VStack(spacing: 12) {
            Card(title: "Overall") {
                HStack(spacing: 6) { Tile(value: "383.4M", label: "Honey made"); Tile(value: "1.52M", label: "Best honey / h") }
                HStack(spacing: 6) { Tile(value: "41h 12m", label: "Time macroing"); Tile(value: "57", label: "Sessions") }
            }
            Pair {
                Card(title: "Honey made per session") { Chart(values: honey).frame(height: 170) }
            } b: {
                Card(title: "Honey per hour") { Chart(values: rate, bars: true).frame(height: 150) }
            }
            Card(title: "Session history") {
                Text("Today 14:02 · 2:10:44 · 2.9M honey · Pine Tree\nToday 09:15 · 1:02:09 · 1.2M honey · Pine Tree\nYesterday 22:40 · 7:58:31 · 10.1M honey · Stump")
                    .font(.system(size: 12)).foregroundStyle(pal.txt).lineSpacing(4)
                ToggleRow(label: "Save session statistics", on: true)
            }
        }
    }
}

// MARK: - Settings (+ Appearance, which really works)

struct SettingsScreen: View {
    @Environment(\.pal) var pal
    @AppStorage("theme") var theme = "default"
    @AppStorage("accent") var accent = 0
    @AppStorage("motion") var motion = 2
    @AppStorage("signedIn") var signedIn = false
    @AppStorage("email") var email = ""

    var body: some View {
        VStack(spacing: 12) {
            Card(title: "Appearance") {
                Text("Theme").font(.system(size: 13)).foregroundStyle(pal.dim)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 6)], spacing: 6) {
                    ForEach(Palette.themes.indices, id: \.self) { i in
                        Button(Palette.themeNames[i]) { theme = Palette.themes[i] }
                            .buttonStyle(Pill(kind: theme == Palette.themes[i] ? .primary : .quiet))
                    }
                }
                Text("Accent colour (picks the Custom accent theme)").font(.system(size: 13)).foregroundStyle(pal.dim).padding(.top, 6)
                HStack(spacing: 8) {
                    ForEach(Palette.accents, id: \.self) { a in
                        Button { accent = Int(a); theme = "custom" } label: {
                            Circle().fill(Color(argb: a)).frame(width: 30, height: 30)
                                .overlay(Circle().stroke(pal.txt, lineWidth: theme == "custom" && UInt32(truncatingIfNeeded: accent) == a ? 2 : 0).padding(-3))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text("Animations").font(.system(size: 13)).foregroundStyle(pal.dim).padding(.top, 6)
                HStack(spacing: 6) {
                    ForEach([2, 1, 0], id: \.self) { m in
                        Button(["Off", "Reduced", "Full"][m]) { motion = m }.buttonStyle(Pill(kind: motion == m ? .primary : .quiet))
                    }
                }
            }
            Card(title: "Floating overlay") {
                ToggleRow(label: "Show floating overlay", on: true)
                Note("On Android the panel floats over Bee Swarm with Start, Stop and the emergency stop. iOS has no floating panels over other apps.")
            }
            Card(title: "Your device") {
                Text("\(UIDevice.current.userInterfaceIdiom == .pad ? "Tablet" : "Phone") · \(UIDevice.current.model)\n\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)\nLook-only build: the macro runs on Android 13+.")
                    .font(.system(size: 13)).foregroundStyle(pal.txt).lineSpacing(3)
            }
            Card(title: "Account") {
                KV(key: "Signed in as", value: email.isEmpty ? "—" : email)
                Button("Sign out") { signedIn = false }.buttonStyle(Pill(kind: .outline))
            }
            Card(title: "Private server") {
                KV(key: "Link", value: "roblox.com/share?code=…")
                DemoButton(title: "Paste private server link")
            }
            Card(title: "Discord webhook") {
                ToggleRow(label: "Send run updates to my Discord", on: false)
                DemoButton(title: "Set webhook URL")
            }
            Card(title: "Overnight") {
                ToggleRow(label: "Keep the screen on during runs", on: true)
                ToggleRow(label: "Rejoin if disconnected", on: true)
            }
            Card(title: "Key sender (keyboard + mouse)") {
                KV(key: "Status", value: "Android only")
                DemoButton(title: "Start key sender on this device")
            }
        }
    }
}
