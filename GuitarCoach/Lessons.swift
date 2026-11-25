import Foundation

/// 和弦：从 6 弦（最粗）到 1 弦。frets 里 -1 = 不扫，0 = 空弦；fingers 是左手手指编号（食指 1、中指 2、无名指 3）。
struct Chord {
    let name: String
    let frets: [Int]
    let fingers: [Int]
}

enum Chords {
    static let all: [String: Chord] = [
        "Em": Chord(name: "Em", frets: [0, 2, 2, 0, 0, 0], fingers: [0, 2, 3, 0, 0, 0]),
        "Am": Chord(name: "Am", frets: [-1, 0, 2, 2, 1, 0], fingers: [0, 0, 2, 3, 1, 0]),
        "C": Chord(name: "C", frets: [-1, 3, 2, 0, 1, 0], fingers: [0, 3, 2, 0, 1, 0]),
        "G": Chord(name: "G", frets: [3, 2, 0, 0, 0, 3], fingers: [2, 1, 0, 0, 0, 3]),
    ]
}

/// 一次练习里的一段。chords 有多个时，每 4 拍换下一个，循环。
struct Segment {
    let minutes: Int
    let short: String
    let title: String
    let chords: [String]
    let tip: String
}

struct Lesson: Identifiable {
    let id: Int
    let name: String
    let segments: [Segment]
}

private let passRule = "过关标准：不看左手，2 秒内能按对一个和弦；来回换和弦时节奏基本不断。达到了进下一次，没达到就把这一次再练一遍，不算退步。"

/// 练习表照搬《12 周计划》的练习方法。
let lessons: [Lesson] = [
    Lesson(id: 0, name: "第 1 次", segments: [
        Segment(minutes: 5, short: "调音", title: "调音", chords: [],
                tip: "用调音器 App 把六根弦调准，调好再回来点「下一段」。"),
        Segment(minutes: 15, short: "Em", title: "Em 单练", chords: ["Em"],
                tip: "先一根一根弹，确认每根都响；再按上、扫一下、松开，重复约 20 次。6 根全扫。"),
        Segment(minutes: 15, short: "Am", title: "Am 单练", chords: ["Am"],
                tip: "同样练法。从 5 弦开始扫，6 弦不扫。"),
        Segment(minutes: 20, short: "Em⇄Am", title: "Em 和 Am 来回换", chords: ["Em", "Am"],
                tip: "每个扫 4 下就换，先慢后快。中指、无名指整体往下挪一根弦，再放上食指。左手可以慢，右手别停。"),
        Segment(minutes: 5, short: "放松", title: "放松", chords: [],
                tip: "甩甩手，指尖疼到发麻就停。" + passRule),
    ]),
    Lesson(id: 1, name: "第 2 次", segments: [
        Segment(minutes: 10, short: "复习", title: "调音 + 复习 Em⇄Am", chords: ["Em", "Am"],
                tip: "先调音，再复习 Em 和 Am 来回换。"),
        Segment(minutes: 15, short: "C", title: "C 单练", chords: ["C"],
                tip: "逐根检查每根都响，按上松开约 20 次。从 5 弦扫。"),
        Segment(minutes: 20, short: "Am⇄C", title: "Am 和 C 来回换", chords: ["Am", "C"],
                tip: "只挪无名指，食指和中指不抬。每个扫 4 下。"),
        Segment(minutes: 10, short: "转圈", title: "Em → Am → C → Am", chords: ["Em", "Am", "C", "Am"],
                tip: "一圈一圈弹，每个扫 4 下。"),
        Segment(minutes: 5, short: "放松", title: "放松", chords: [],
                tip: "甩甩手。" + passRule),
    ]),
]
