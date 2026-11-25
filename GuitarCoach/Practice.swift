import SwiftUI
import Observation
import UIKit

/// 一次练习的状态：练到第几段、还剩多久、节拍器打到第几拍。
@Observable
final class Practice {
    var lessonIndex: Int {
        didSet { UserDefaults.standard.set(lessonIndex, forKey: "lesson") }
    }
    var bpm: Int {
        didSet { UserDefaults.standard.set(bpm, forKey: "bpm") }
    }
    var segIndex = 0
    var remaining: TimeInterval = 0
    var running = false
    var finished = false
    var metroOn = false
    var beat: Int?

    @ObservationIgnored private let metro = Metronome()
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var lastTick = Date()

    init() {
        let saved = UserDefaults.standard.integer(forKey: "lesson")
        lessonIndex = lessons.indices.contains(saved) ? saved : 0
        let savedBpm = UserDefaults.standard.integer(forKey: "bpm")
        bpm = savedBpm == 0 ? 60 : savedBpm
        remaining = fullTime

        let t = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }

    // MARK: 读

    var lesson: Lesson { lessons[lessonIndex] }
    var segment: Segment { lesson.segments[segIndex] }
    var fullTime: TimeInterval { TimeInterval(segment.minutes * 60) }
    var isLastSegment: Bool { segIndex == lesson.segments.count - 1 }

    private var bar: Int { (beat ?? 0) / 4 }
    var currentChord: String? {
        let c = segment.chords
        return c.isEmpty ? nil : c[bar % c.count]
    }
    var nextChord: String? {
        let c = segment.chords
        return c.count > 1 ? c[(bar + 1) % c.count] : nil
    }
    /// 第 4 拍：提醒准备换和弦
    var readyForNext: Bool { (beat ?? -1) % 4 == 3 }

    var playTitle: String {
        running ? "暂停" : (remaining < fullTime ? "继续" : "开始")
    }

    // MARK: 操作

    func toggleRun() { running ? pause() : start() }

    func start() {
        running = true
        lastTick = Date()
        if !segment.chords.isEmpty { startMetro() }
        UIApplication.shared.isIdleTimerDisabled = true  // 练的时候屏幕不熄
    }

    func pause() {
        running = false
        stopMetro()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func toggleMetro() { metroOn ? stopMetro() : startMetro() }

    func changeBpm(by delta: Int) {
        bpm = min(160, max(40, bpm + delta))
        if metroOn {
            let cur = metro.currentBeat ?? 0
            metro.start(bpm: bpm, fromBeat: cur / 4 * 4)
        }
    }

    func goTo(_ index: Int) {
        guard index < lesson.segments.count else { finish(); return }
        segIndex = index
        remaining = fullTime
        stopMetro()
        if running {
            lastTick = Date()
            if !segment.chords.isEmpty { startMetro() }
        }
    }

    func selectLesson(_ index: Int) {
        pause()
        lessonIndex = index
        segIndex = 0
        finished = false
        remaining = fullTime
    }

    private func finish() {
        pause()
        finished = true
    }

    private func startMetro() {
        metro.start(bpm: bpm)
        metroOn = true
    }

    private func stopMetro() {
        metro.stop()
        metroOn = false
        beat = nil
    }

    private func tick() {
        let now = Date()
        if running {
            remaining -= now.timeIntervalSince(lastTick)
            if remaining <= 0 {
                metro.chime()
                goTo(segIndex + 1)
            }
        }
        lastTick = now
        // 换速度重启的一瞬间还没出声，保持上一拍，免得和弦跳回第一个
        if let b = metro.currentBeat {
            if b != beat { beat = b }
        } else if !metro.isRunning, beat != nil {
            beat = nil
        }
    }
}
