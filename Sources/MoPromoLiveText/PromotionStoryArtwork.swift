#if os(iOS)
import SwiftUI

struct PromotionStoryArtwork: View {
    let motif: PromotionStory.Motif
    let progress: Double
    let ink: Color
    let surface: Color
    let inset: CGFloat
    private var arrival: Double {
        let p = min(1, max(0, (progress - 0.28) / 0.28))
        return p * p * (3 - 2 * p)
    }
    var body: some View {
        ZStack {
            switch motif {
            case .paperReunion: board
            case .pageAssembly: page
            case .speakingUp: conversation
            }
        }
        .frame(width: 68, height: 54)
        .clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
    private var board: some View {
        ZStack {
            Image(systemName: "tray").font(.system(size: 34, weight: .light)).foregroundStyle(ink)
                .offset(x: CGFloat(-50 * arrival), y: 8).opacity(1 - arrival)
            RoundedRectangle(cornerRadius: 4).stroke(ink.opacity(0.65), lineWidth: 1)
                .frame(width: 58, height: 42).opacity(arrival)
            ForEach(0..<3) { i in
                RoundedRectangle(cornerRadius: 1.5).fill(surface)
                    .overlay { RoundedRectangle(cornerRadius: 1.5).stroke(ink, lineWidth: 1) }
                    .overlay {
                        Image(systemName: i == 1 ? "photo" : "text.alignleft")
                            .font(.system(size: 8)).foregroundStyle(ink)
                    }
                    .frame(width: 16, height: 22)
                    .rotationEffect(.degrees(Double(i - 1) * 28 * (1 - arrival)))
                    .offset(x: CGFloat(i - 1) * 18, y: CGFloat(36 * (1 - arrival)))
                    .opacity(arrival)
            }
            Image(systemName: "pin.fill").font(.system(size: 9)).foregroundStyle(ink)
                .offset(y: -17).opacity(arrival)
        }
    }
    private var page: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 2).fill(surface)
                .overlay { RoundedRectangle(cornerRadius: 2).stroke(ink, lineWidth: 1.2) }
                .frame(width: 37, height: 48).opacity(arrival)
            ForEach(0..<3) { i in
                RoundedRectangle(cornerRadius: 1.5).fill(surface)
                    .overlay { RoundedRectangle(cornerRadius: 1.5).stroke(ink.opacity(0.8), lineWidth: 1) }
                    .overlay { Image(systemName: "photo").font(.system(size: 11)).foregroundStyle(ink) }
                    .frame(width: 27 - 7 * arrival, height: 23 - 6 * arrival)
                    .rotationEffect(.degrees(Double(i - 1) * 22 * (1 - arrival)))
                    .offset(x: CGFloat(i - 1) * CGFloat(18 * (1 - arrival)),
                            y: CGFloat(i == 0 ? -9 : 5) * CGFloat(arrival))
                    .opacity(i == 2 ? 1 - arrival : 1)
            }
            VStack(alignment: .leading, spacing: 3) {
                Capsule().frame(width: 22, height: 1)
                Capsule().frame(width: 16, height: 1)
            }.foregroundStyle(ink.opacity(0.65)).offset(y: 17).opacity(arrival)
        }
    }
    private var conversation: some View {
        ZStack {
            Image(systemName: "bubble.left").font(.system(size: 44, weight: .light)).foregroundStyle(ink)
            HStack(spacing: 4) {
                ForEach(0..<3) { i in
                    Capsule().fill(ink)
                        .frame(width: 3, height: 3 + CGFloat(arrival * Double(i == 1 ? 19 : 10)))
                        .offset(y: CGFloat((1 - arrival) * sin(progress * 22 - Double(i)) * 2))
                }
            }.offset(y: -2)
        }
    }
}
#endif
