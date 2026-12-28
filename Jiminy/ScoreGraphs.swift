import SwiftUI

enum ScoreScale {
    // Match the paper journal, with high scores at the left of each plot.
    static let values = [5, 4, 3, 2, 1]
    static func color(_ value: Int) -> Color {
        switch value {
        case 5: Color(hex: 0x409B75)
        case 4: Color(hex: 0xB8B55B)
        case 3: Color(hex: 0xE8AB43)
        case 2: Color(hex: 0xE77752)
        default: Color(hex: 0xD95569)
        }
    }
}

struct ScoreGraphs: View {
    @Environment(\.journalTypeface) private var typeface
    let month: Month
    let scores: MonthScores
    let last: Int
    let locked: Bool
    @Binding var day: Int
    let width: CGFloat
    let height: CGFloat
    let labelHeight: CGFloat
    @State private var editing = false

    private var compact: Bool { width < 220 }
    private var gap: CGFloat { compact ? 5 : 14 }
    private var plotWidth: CGFloat { (width - 2 * gap) / 2 }
    private var row: CGFloat { height / CGFloat(month.count) }

    var body: some View {
        HStack(spacing: gap) {
            ForEach(ScoreKind.allCases, id: \.self) { kind in
                VStack(spacing: 0) {
                    heading(kind)
                    VStack(spacing: 0) {
                        ForEach(1...month.count, id: \.self) { date in
                            Button {
                                day = date
                                editing = true
                            } label: {
                                Color.clear.frame(width: plotWidth, height: row).contentShape(Rectangle())
                            }
                            .disabled(locked || date > last)
                            .accessibilityIdentifier("plot-\(kind.rawValue)-\(date)")
                            .accessibilityLabel("\(kind.title), \(month.name) \(date)")
                            .accessibilityValue(scores[kind, date].map { "\($0) out of 5" } ?? "Unrated")
                            .help(locked ? kind.title : "Rate \(month.name) \(date)")
                        }
                    }
                    .background { plot(kind) }
                }
                .frame(width: plotWidth)
            }
        }
        .padding(.leading, gap)
        .frame(width: width, height: height + labelHeight)
        .sheet(isPresented: $editing) {
            ScoreEditor(month: month, day: $day, last: last)
                .preferredColorScheme(.light)
        }
    }

    private func heading(_ kind: ScoreKind) -> some View {
        // Break both titles together so the scales share a baseline.
        let stacked = plotWidth < 84
        return VStack(spacing: compact ? 2 : 4) {
            Text(stacked ? kind.title.replacingOccurrences(of: " ", with: "\n") : kind.title)
                .font(typeface.text(compact ? 14 : 20, weight: 600))
                .lineLimit(stacked ? 2 : 1).minimumScaleFactor(0.6)
                .multilineTextAlignment(.center)
                .frame(width: plotWidth, height: compact ? 30 : 26)
                .accessibilityLabel(kind.title)
            HStack(spacing: 0) {
                ForEach(ScoreScale.values, id: \.self) { score in
                    Text(String(score))
                        .font(typeface.text(compact ? 11 : 15, weight: 500))
                        .lineLimit(1).minimumScaleFactor(0.75)
                        .frame(width: plotWidth / 5)
                }
            }
            .accessibilityHidden(true)
        }
        .frame(width: plotWidth, height: labelHeight)
        .background(LinearGradient(stops: [
            .init(color: .clear, location: 0),
            .init(color: Color.paper.opacity(0.64), location: 0.27),
            .init(color: Color.paper.opacity(0.72), location: 1)
        ], startPoint: .top, endPoint: .bottom))
    }

    private func plot(_ kind: ScoreKind) -> some View {
        Canvas { context, size in
            let step = size.width / 5
            let days = month.count
            let pitch = size.height / CGFloat(days)
            for (index, value) in ScoreScale.values.enumerated() {
                let band = CGRect(x: CGFloat(index) * step, y: 0, width: step, height: size.height)
                let color = ScoreScale.color(value)
                context.fill(Path(band), with: .color(color.opacity(0.15)))
                context.fill(Path(CGRect(x: band.minX, y: 0, width: step, height: pitch * CGFloat(last))),
                             with: .color(color.opacity(0.28)))
            }
            context.stroke(Path(CGRect(origin: .zero, size: size)), with: .color(.rule), lineWidth: 0.8)
            var line = Path()
            var points = Path()
            var selected: CGPoint?
            var connected = false
            let radius: CGFloat = compact ? 1.8 : 2.9
            for date in 1...last {
                guard let value = scores[kind, date] else {
                    connected = false
                    continue
                }
                let point = CGPoint(x: (5.5 - CGFloat(value)) * step, y: (CGFloat(date) - 0.5) * pitch)
                if connected { line.addLine(to: point) } else { line.move(to: point) }
                connected = true
                points.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius,
                                             width: 2 * radius, height: 2 * radius))
                if date == day { selected = point }
            }
            context.stroke(line, with: .color(.ink),
                           style: StrokeStyle(lineWidth: compact ? 1.35 : 2, lineCap: .round, lineJoin: .round))
            context.fill(points, with: .color(.ink))
            if let point = selected {
                let r = radius + 1.6
                let dot = Path(ellipseIn: CGRect(x: point.x - r, y: point.y - r, width: 2 * r, height: 2 * r))
                context.fill(dot, with: .color(.paper))
                context.stroke(dot, with: .color(.ink), lineWidth: 1.6)
            }
        }
        .allowsHitTesting(false)
    }
}
