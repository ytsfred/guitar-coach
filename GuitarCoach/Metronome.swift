import AVFoundation

/// 节拍器：把一小节（4 拍）的咔哒声做成一段音频循环播放，节拍准；
/// 当前第几拍从播放进度算出来，界面拿它来亮拍点、换和弦。
final class Metronome {
    private let engine = AVAudioEngine()
    private let clickPlayer = AVAudioPlayerNode()
    private let chimePlayer = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var framesPerBeat: AVAudioFramePosition = 44_100
    private var beatBase = 0
    private(set) var isRunning = false

    init() {
        engine.attach(clickPlayer)
        engine.attach(chimePlayer)
        engine.connect(clickPlayer, to: engine.mainMixerNode, format: format)
        engine.connect(chimePlayer, to: engine.mainMixerNode, format: format)
    }

    /// 用「播放」类音频会话：手机静音键拨下去也照样有声音。
    private func prepare() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        if !engine.isRunning { try? engine.start() }
    }

    /// 从第 fromBeat 拍开始打（换速度时接着当前这一小节，和弦不乱跳）。
    func start(bpm: Int, fromBeat: Int = 0) {
        prepare()
        clickPlayer.stop()
        beatBase = fromBeat
        clickPlayer.scheduleBuffer(barBuffer(bpm: bpm), at: nil, options: .loops)
        clickPlayer.play()
        isRunning = true
    }

    func stop() {
        clickPlayer.stop()
        isRunning = false
    }

    /// 从开始打到现在是第几拍（0 起算）；还没出声时为 nil。
    var currentBeat: Int? {
        guard isRunning,
              let nodeTime = clickPlayer.lastRenderTime,
              let playerTime = clickPlayer.playerTime(forNodeTime: nodeTime),
              playerTime.sampleTime >= 0 else { return nil }
        return beatBase + Int(playerTime.sampleTime / framesPerBeat)
    }

    /// 一段练完的提示音：叮咚两声。
    func chime() {
        prepare()
        let sr = format.sampleRate
        let total = AVAudioFrameCount(sr * 1.0)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: total) else { return }
        buf.frameLength = total
        let data = buf.floatChannelData![0]
        for n in 0..<Int(total) { data[n] = 0 }
        addTone(data, start: 0, length: Int(sr * 0.5), freq: 880, vol: 0.5, decay: 6)
        addTone(data, start: Int(sr * 0.18), length: Int(sr * 0.8), freq: 1320, vol: 0.5, decay: 5)
        chimePlayer.scheduleBuffer(buf, at: nil, options: .interrupts)
        chimePlayer.play()
    }

    private func barBuffer(bpm: Int) -> AVAudioPCMBuffer {
        let sr = format.sampleRate
        let fpb = AVAudioFrameCount(sr * 60 / Double(bpm))
        framesPerBeat = AVAudioFramePosition(fpb)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: fpb * 4)!
        buf.frameLength = fpb * 4
        let data = buf.floatChannelData![0]
        for n in 0..<Int(fpb * 4) { data[n] = 0 }
        for beat in 0..<4 {
            let accent = beat == 0  // 第 1 拍更高更响
            addTone(data, start: beat * Int(fpb), length: min(Int(sr * 0.05), Int(fpb)),
                    freq: accent ? 1600 : 1000, vol: accent ? 0.8 : 0.45, decay: 60)
        }
        return buf
    }

    private func addTone(_ data: UnsafeMutablePointer<Float>, start: Int, length: Int,
                         freq: Double, vol: Float, decay: Double) {
        let sr = format.sampleRate
        for n in 0..<length {
            let t = Double(n) / sr
            data[start + n] += vol * Float(exp(-t * decay) * sin(2 * .pi * freq * t))
        }
    }
}
