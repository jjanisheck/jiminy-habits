import SwiftUI

enum ScoreScale {
    static let values = [5, 4, 3, 2, 1]
    static let bands = [0x16182F, 0x242642, 0x393960, 0x242642, 0x16182F]
    // Left to right, matching the score labels from 5 through 1.
    static let traceGradient = Gradient(colors: [
        0xFF5055, 0xFF952B, 0xFFDA32, 0x42DD78, 0x338BFF
    ].map(Color.init(hex:)))

    // Sample the same five shades from edge to edge for any habit group.
    static func habitBand(at index: Int, count: Int) -> Int {
        let position = Double(index * (bands.count - 1)) / Double(max(1, count - 1))
        return bands[Int(position.rounded())]
    }
}

struct ScoreGraphs: View {
    @Environment(\.journalTypeface) private var typeface
    @Environment(\.columnTitleHeight) private var titleHeight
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
    private var gap: CGFloat { compact ? 5 : min(width * 0.083, 45) }
    private var plotWidth: CGFloat { width / 2 - gap }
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
            ScoreEditor(month: month, day: $day, last: last).preferredColorScheme(.dark)
        }
    }

    private func heading(_ kind: ScoreKind) -> some View {
        let numberSize = min(labelHeight * 0.28, compact ? 10 : 15)
        return VStack(spacing: compact ? 1 : 3) {
            ColumnHeading(title: kind == .day ? "RATING" : "SLEEP", availableWidth: plotWidth)
                .frame(height: titleHeight * 1.1, alignment: .bottom)
                .accessibilityLabel(kind.title)
            HStack(spacing: 0) {
                ForEach(ScoreScale.values, id: \.self) { score in
                    Text(String(score))
                        .font(typeface.text(numberSize, weight: 700))
                        .lineLimit(1).minimumScaleFactor(0.75)
                        .frame(width: plotWidth / 5)
                }
            }
            .accessibilityHidden(true)
        }
        .frame(width: plotWidth, height: labelHeight)
    }

    private func plot(_ kind: ScoreKind) -> some View {
        ZStack(alignment: .top) {
            HStack(spacing: 0) {
                ForEach(ScoreScale.bands.indices, id: \.self) { i in
                    Color(hex: ScoreScale.bands[i])
                }
            }
            .frame(width: plotWidth)
            .overlay { DayRules(count: month.count) }
            .clipShape(RoundedRectangle(cornerRadius: min(13, plotWidth * 0.1), style: .continuous))
            .overlay(alignment: .leading) {
                Color.rule.frame(width: compact ? 0.5 : 1).offset(x: -gap / 2)
            }
            RoundedRectangle(cornerRadius: min(6, row * 0.24))
                .fill(Color.selection)
                .frame(width: plotWidth + min(12, gap * 0.5), height: row)
                .offset(y: CGFloat(day - 1) * row)
            trace(kind)
                .frame(width: plotWidth, height: height)
        }
        .frame(width: plotWidth, height: height)
        .allowsHitTesting(false)
    }

    private func trace(_ kind: ScoreKind) -> some View {
        Canvas { context, size in
            let step = size.width / 5
            let pitch = size.height / CGFloat(month.count)
            let radius = min(6.1, step * 0.23, pitch * 0.26)
            var line = Path()
            var points = Path()
            var selected: CGPoint?
            var connected = false
            for date in 1...last {
                guard let value = scores[kind, date] else { connected = false; continue }
                let point = CGPoint(x: (5.5 - CGFloat(value)) * step, y: (CGFloat(date) - 0.5) * pitch)
                if connected { line.addLine(to: point) } else { line.move(to: point) }
                connected = true
                points.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius,
                                             width: 2 * radius, height: 2 * radius))
                if date == day { selected = point }
            }
            let stroke = min(2.4, max(1.3, radius * 0.48))
            // Share the same gradient across the line, points and selected ring.
            // Its endpoints are the centers of the 5 and 1 columns.
            let rainbow = GraphicsContext.Shading.linearGradient(
                ScoreScale.traceGradient,
                startPoint: CGPoint(x: step / 2, y: 0),
                endPoint: CGPoint(x: size.width - step / 2, y: 0)
            )
            context.addFilter(.shadow(color: .purple.opacity(0.7), radius: 1.5, x: 0, y: 0))
            context.stroke(line, with: rainbow,
                           style: StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round))
            context.fill(points, with: rainbow)
            if let point = selected {
                let r = radius * 1.36
                let dot = Path(ellipseIn: CGRect(x: point.x - r, y: point.y - r, width: 2 * r, height: 2 * r))
                context.fill(dot, with: .color(Color(hex: 0x6338B9)))
                context.stroke(dot, with: rainbow, lineWidth: stroke)
            }
        }
    }
}
