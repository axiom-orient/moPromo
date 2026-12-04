#if os(iOS)
import SwiftUI

struct PromotionStoryArtwork: View {
    let motif: PromotionStory.Motif
    let progress: Double
    let ink: Color
    let surface: Color
    let inset: CGFloat

    private func ease(_ start: Double, _ end: Double) -> Double {
        let value = min(1, max(0, (progress - start) / (end - start)))
        return value * value * (3 - 2 * value)
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let arrival = ease(0.30, 0.58)
            let gathering = ease(0.68, 0.87)
            let compact = ease(0.58, 0.70)
            let leave = ease(0.16, 0.30)
            let ending = 1 - ease(0.87, 1)
            ZStack {
                Canvas { graphics, size in
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: 82))
                    path.addCurve(to: CGPoint(x: size.width, y: 60),
                                  control1: CGPoint(x: size.width * 0.3, y: CGFloat(92 - 28 * arrival)),
                                  control2: CGPoint(x: size.width * 0.7, y: CGFloat(44 + 30 * gathering)))
                    graphics.stroke(path, with: .color(ink.opacity(0.08 + 0.04 * arrival)), lineWidth: 16)
                    for index in 0..<8 {
                        let x = CGFloat(index) * size.width / 7
                        let point = CGRect(x: x + CGFloat(5 * sin(progress * 5 + Double(index))),
                                           y: 75, width: 2, height: 2)
                        graphics.fill(Path(ellipseIn: point), with: .color(ink.opacity(0.08 * ending)))
                    }
                }
                .clipped()
                VStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(surface)
                        .overlay { RoundedRectangle(cornerRadius: 8).stroke(ink.opacity(0.7), lineWidth: 1.4) }
                        .frame(width: 28, height: 22)
                        .overlay(alignment: .bottom) { eyes.padding(.bottom, 5) }
                    HStack(spacing: 10) {
                        Capsule().frame(width: 3, height: 7)
                        Capsule().frame(width: 3, height: 7)
                    }.foregroundStyle(ink)
                }
                .rotationEffect(.degrees(-9 * leave))
                .position(x: width - 54 + CGFloat(62 * leave), y: 62)
                .opacity(1 - leave)
                ForEach(0..<3) { index in
                    paper(index)
                        .scaleEffect(1 - 0.65 * compact)
                        .rotationEffect(.degrees(Double(index - 1) * 13 * (1 - gathering)))
                        .position(
                            x: ((width + 28 + CGFloat(index * 22)) * CGFloat(1 - arrival)
                                + (inset + 22 + CGFloat(index * 12)) * CGFloat(arrival)
                                + CGFloat(index - 1) * 5 * CGFloat(gathering)) * CGFloat(1 - compact)
                                + (inset + 12 + CGFloat(index - 1) * 3) * CGFloat(compact),
                            y: 58 + CGFloat(index % 2 == 0 ? -3 : 5) * CGFloat(1 - gathering))
                        .opacity(arrival * ending)
                }
                RoundedRectangle(cornerRadius: 4)
                    .stroke(ink.opacity(0.6), lineWidth: 1.4)
                    .frame(width: 65 - 41 * compact, height: 37 - 13 * compact)
                    .position(x: inset + 34 - CGFloat(22 * compact), y: 57)
                    .opacity(gathering * ending)
                if motif == .speakingUp {
                    Image(systemName: "bubble.left.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(ink.opacity(0.14))
                        .overlay {
                            HStack(spacing: 3) {
                                ForEach(0..<3) { _ in Circle().fill(ink).frame(width: 2, height: 2) }
                            }
                        }
                        .scaleEffect(1 - 0.5 * compact)
                        .position(x: inset + 39 - CGFloat(27 * compact), y: 53)
                        .opacity(arrival * ending)
                }
            }
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }

    private var eyes: some View {
        HStack(spacing: 5) {
            Circle().frame(width: 1.8, height: 1.8)
            Circle().frame(width: 1.8, height: 1.8)
        }
        .foregroundStyle(ink)
    }

    private func paper(_ index: Int) -> some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(surface)
            .overlay { RoundedRectangle(cornerRadius: 2).stroke(ink.opacity(0.8), lineWidth: 1.2) }
            .overlay(alignment: .top) {
                Image(systemName: index == 1 || motif == .pageAssembly ? "photo" : "line.3.horizontal")
                    .font(.system(size: 9)).foregroundStyle(ink.opacity(0.8))
                    .padding(.top, 4)
            }
            .overlay(alignment: .bottom) { eyes.padding(.bottom, 4) }
            .frame(width: 21, height: 29)
    }
}
#endif
