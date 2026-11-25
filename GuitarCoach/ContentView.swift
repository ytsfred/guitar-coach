import SwiftUI

/// 配色取自调音器：对准了亮绿，第 1 拍琥珀。深色模式自动切换。
enum Palette {
    static let bg = dynamic(0xEEF1EE, 0x0E1311)
    static let panel = dynamic(0xFFFFFF, 0x172019)
    static let line = dynamic(0xD3DBD6, 0x283330)
    static let accent = dynamic(0x13804F, 0x3CCF8E)
    static let accentInk = dynamic(0xFFFFFF, 0x08120D)
    static let accentSoft = dynamic(0xD9EDE2, 0x143024)
    static let beatOne = dynamic(0xB86F00, 0xF0A630)
    static let mute = dynamic(0xC0402A, 0xFF7A5C)

    private static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

private func numberFont(_ size: CGFloat) -> Font {
    .system(size: size, weight: .bold).width(.condensed)
}

private func clock(_ t: TimeInterval) -> String {
    let s = max(0, Int(t.rounded(.up)))
    return String(format: "%02d:%02d", s / 60, s % 60)
}

struct ContentView: View {
    @State private var p = Practice()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            if p.finished {
                FinishView(p: p)
            } else {
                practice
            }
        }
        // 切出去（比如去开调音器）就先暂停，回来点「继续」
        .onChange(of: scenePhase) { _, phase in
            if phase == .background, p.running { p.pause() }
        }
    }

    private var practice: some View {
        VStack(spacing: 12) {
            header
            strip
            VStack(alignment: .leading, spacing: 2) {
                Text(p.segment.title).font(.title3.bold())
                Text(p.segment.tip).font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            board
            dock
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var header: some View {
        HStack {
            Text("吉他陪练").font(.headline)
            Spacer()
            Picker("第几次", selection: Binding(get: { p.lessonIndex }, set: { p.selectLesson($0) })) {
                ForEach(lessons) { Text($0.name).tag($0.id) }
            }
            .pickerStyle(.segmented)
            .frame(width: 170)
        }
    }

    private var strip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(Array(p.lesson.segments.enumerated()), id: \.offset) { i, s in
                    Button { p.goTo(i) } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(s.short).font(.footnote.weight(.semibold)).lineLimit(1)
                            Text("\(s.minutes) 分").font(.caption2).foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 8).padding(.vertical, 6)
                        .frame(width: max(58, CGFloat(s.minutes) * 4.6), alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(i == p.segIndex ? Palette.accentSoft : Palette.panel))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(i == p.segIndex ? Palette.accent : Palette.line))
                        .opacity(i < p.segIndex ? 0.4 : 1)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var board: some View {
        VStack(spacing: 10) {
            if let cur = p.currentChord, let chord = Chords.all[cur] {
                HStack(alignment: .bottom, spacing: 14) {
                    chordCard(chord, big: true, label: p.nextChord == nil ? nil : "现在")
                    if let n = p.nextChord, let next = Chords.all[n] {
                        chordCard(next, big: false, label: "下一个")
                            .opacity(p.readyForNext ? 1 : 0.4)
                            .offset(y: p.readyForNext ? -6 : 0)
                            .animation(.easeOut(duration: 0.12), value: p.readyForNext)
                    }
                }
                .frame(maxHeight: .infinity)
            } else {
                VStack(spacing: 4) {
                    Text("不按和弦").font(numberFont(40))
                    Text("这一段看上面的提示").foregroundStyle(.secondary)
                }
                .frame(maxHeight: .infinity)
            }
            beats
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 18).fill(Palette.panel))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.line))
    }

    private func chordCard(_ chord: Chord, big: Bool, label: String?) -> some View {
        VStack(spacing: 2) {
            Text(chord.name).font(numberFont(big ? 52 : 30))
            ChordDiagram(chord: chord)
                .frame(maxWidth: big ? 200 : 116, maxHeight: big ? .infinity : 142)
            if let label {
                Text(label).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var beats: some View {
        HStack(spacing: 12) {
            ForEach(0..<4, id: \.self) { k in
                let on = p.beat.map { $0 % 4 == k } ?? false
                Text("\(k + 1)")
                    .font(numberFont(16))
                    .frame(width: 30, height: 30)
                    .foregroundStyle(on ? (k == 0 ? Palette.accentInk : Palette.bg) : Color.secondary)
                    .background(Circle().fill(on ? (k == 0 ? Palette.beatOne : Color.primary) : Color.clear))
                    .overlay(Circle().stroke(on ? Color.clear : Palette.line, lineWidth: 2))
            }
        }
    }

    private var dock: some View {
        VStack(spacing: 10) {
            HStack {
                Text(clock(p.remaining)).font(numberFont(60)).monospacedDigit()
                Spacer()
                Button { p.toggleRun() } label: {
                    Text(p.playTitle)
                        .font(.title3.bold())
                        .foregroundStyle(Palette.accentInk)
                        .frame(minWidth: 118, minHeight: 64)
                        .background(Capsule().fill(Palette.accent))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 8) {
                Button(p.isLastSegment ? "练完" : "下一段") { p.goTo(p.segIndex + 1) }
                    .buttonStyle(Chip())
                Button("节拍器") { p.toggleMetro() }
                    .buttonStyle(Chip(on: p.metroOn))
                Spacer()
                Button("−") { p.changeBpm(by: -4) }.buttonStyle(Chip())
                VStack(spacing: 0) {
                    Text("\(p.bpm)").font(numberFont(24)).monospacedDigit()
                    Text("拍/分").font(.caption2).foregroundStyle(.secondary)
                }
                .frame(minWidth: 50)
                Button("+") { p.changeBpm(by: 4) }.buttonStyle(Chip())
            }
        }
        .padding(.vertical, 10)
    }
}

struct Chip: ButtonStyle {
    var on = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline)
            .padding(.horizontal, 12).padding(.vertical, 9)
            .foregroundStyle(on ? Palette.bg : Color.primary)
            .background(RoundedRectangle(cornerRadius: 12).fill(on ? Color.primary : Palette.panel))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? Color.clear : Palette.line))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct FinishView: View {
    let p: Practice
    @State private var copied = false
    private let logLine = "吉他 1 小时 [[12 周计划]]"

    var body: some View {
        VStack(spacing: 14) {
            Text("练完了").font(.largeTitle.bold())
            Text("把这行贴进今天日记：").foregroundStyle(.secondary)
            Text(logLine)
                .font(.body.monospaced())
                .textSelection(.enabled)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Palette.panel))
            HStack {
                Button(copied ? "已复制" : "复制") {
                    UIPasteboard.general.string = logLine
                    copied = true
                }
                .buttonStyle(Chip())
                Button("再来一遍") { p.selectLesson(p.lessonIndex) }
                    .buttonStyle(Chip())
            }
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
