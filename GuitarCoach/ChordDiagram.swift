import SwiftUI

/// 和弦指法图：竖着 6 根弦（左 6 弦、右 1 弦），横着 4 个品；× 不扫，○ 空弦，黑点里是手指编号。
struct ChordDiagram: View {
    let chord: Chord

    var body: some View {
        Canvas { ctx, size in
            // 按 230 × 280 的设计稿画，再整体缩放
            let k = min(size.width / 230, size.height / 280)
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * k, y: y * k) }
            let x0: CGFloat = 40, dx: CGFloat = 30, y0: CGFloat = 50, fh: CGFloat = 55, frets = 4
            let xs = { (i: Int) in x0 + CGFloat(i) * dx }
            let bottom = y0 + CGFloat(frets) * fh

            for f in 0...frets {
                let y = y0 + CGFloat(f) * fh
                var line = Path()
                line.move(to: p(xs(0), y)); line.addLine(to: p(xs(5), y))
                ctx.stroke(line, with: .color(.primary.opacity(f == 0 ? 1 : 0.3)), lineWidth: (f == 0 ? 7 : 2) * k)
                if f > 0 {
                    ctx.draw(Text("\(f)品").font(.system(size: 14 * k)).foregroundStyle(.secondary),
                             at: p(20, y - fh / 2))
                }
            }
            for i in 0..<6 {
                var s = Path()
                s.move(to: p(xs(i), y0)); s.addLine(to: p(xs(i), bottom))
                ctx.stroke(s, with: .color(.primary.opacity(0.6)), lineWidth: (2.8 - CGFloat(i) * 0.32) * k)
                ctx.draw(Text("\(6 - i)").font(.system(size: 12 * k)).foregroundStyle(.tertiary),
                         at: p(xs(i), bottom + 16))
            }
            for (i, f) in chord.frets.enumerated() {
                if f == -1 {
                    ctx.draw(Text("×").font(.system(size: 24 * k, weight: .bold)).foregroundStyle(Palette.mute),
                             at: p(xs(i), y0 - 22))
                } else if f == 0 {
                    let r: CGFloat = 7
                    let rect = CGRect(origin: p(xs(i) - r, y0 - 20 - r), size: CGSize(width: 2 * r * k, height: 2 * r * k))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(.primary.opacity(0.6)), lineWidth: 2 * k)
                } else {
                    let cy = y0 + (CGFloat(f) - 0.5) * fh
                    let r: CGFloat = 14
                    let rect = CGRect(origin: p(xs(i) - r, cy - r), size: CGSize(width: 2 * r * k, height: 2 * r * k))
                    ctx.fill(Path(ellipseIn: rect), with: .color(.primary))
                    ctx.draw(Text("\(chord.fingers[i])").font(.system(size: 16 * k, weight: .bold)).foregroundStyle(Palette.bg),
                             at: p(xs(i), cy))
                }
            }
        }
        .aspectRatio(230.0 / 280.0, contentMode: .fit)
        .accessibilityLabel("\(chord.name) 和弦指法")
    }
}
