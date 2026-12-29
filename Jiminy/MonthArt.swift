import SwiftUI

/// Panoramas share a 170-point horizon. Extra width reveals more scenery on the left.
struct MonthArt: View {
    let month: Int
    var compact = false

    var body: some View {
        Canvas { context, size in
            guard size.height > 0, size.width > 0 else { return }
            let scale = size.height / 170
            context.scaleBy(x: scale, y: scale)
            Panorama(canvas: context, w: size.width / scale, month: month, compact: compact).draw()
        }
        .overlay {
            LinearGradient(stops: [
                .init(color: Color(hex: 0x070919).opacity(0.73), location: 0),
                .init(color: .clear, location: 0.25),
                .init(color: Color(hex: 0x09091C).opacity(0.37), location: 0.49),
                .init(color: .clear, location: 0.65),
                .init(color: Color(hex: 0x06081A).opacity(0.84), location: 0.91),
                .init(color: Color(hex: 0x070919), location: 1)
            ], startPoint: .leading, endPoint: .trailing)
        }
        .overlay {
            LinearGradient(stops: [.init(color: .clear, location: 0.58),
                                   .init(color: Color(hex: 0x070919), location: 1)],
                           startPoint: .top, endPoint: .bottom)
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct Panorama {
    typealias Point = (CGFloat, CGFloat)
    let canvas: GraphicsContext
    let w: CGFloat
    let month: Int
    let compact: Bool
    let midnight = 0x080D20
    let gold = 0xFFCB79
    let snow = 0xC4E3FF
    // Keep the main scene out from under the centered month title.
    var x: CGFloat {
        let right = w * 0.58
        let blend = min(1, max(0, (w - 900) / 260))
        return right + (w * 0.69 - right) * blend
    }

    // Sky at the horizon, far hills, near hills, foreground, moonlight.
    static let colors = [
        [0x226083, 0x35577B, 0x193951, 0x0B1E31, 0x98F6D6],
        [0x754165, 0x544269, 0x342840, 0x20172C, 0xFFD1CC],
        [0x266B74, 0x306460, 0x164740, 0x0D282F, 0xA9EBBE],
        [0x824974, 0x633B66, 0x39284D, 0x211934, 0xFFC1DB],
        [0x484C8A, 0x414273, 0x234855, 0x102C31, 0xFCD381],
        [0x236499, 0x37567C, 0x253C64, 0x10243D, 0xFFE8BD],
        [0x533682, 0x3B3469, 0x242046, 0x13162D, 0xF7B7ED],
        [0xAD524D, 0x823C49, 0x502639, 0x2A1729, 0xFFCC73],
        [0xAB6543, 0x844248, 0x553149, 0x2E2031, 0xFFE0A0],
        [0x874343, 0x592E47, 0x311F3A, 0x181529, 0xFFA95C],
        [0x71404C, 0x68373B, 0x3C2739, 0x141A30, 0xFFE1B6],
        [0x454587, 0x414473, 0x27305A, 0x141C3B, 0xFFE1A8]
    ]
    var c: [Int] { Self.colors[month - 1] }

    func path(_ points: [Point]) -> Path {
        Path { $0.addLines(points.map { CGPoint(x: $0.0, y: $0.1) }) }
    }

    func shape(_ points: [Point], _ color: Int, _ alpha: Double = 1) {
        canvas.fill(path(points), with: .color(Color(hex: color).opacity(alpha)))
    }

    func stroke(_ points: [Point], _ color: Int, _ width: CGFloat = 1, _ opacity: Double = 1) {
        canvas.stroke(path(points), with: .color(Color(hex: color).opacity(opacity)),
                      style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Int, _ opacity: Double = 1) {
        canvas.fill(Path(ellipseIn: CGRect(x: x-r, y: y-r, width: r*2, height: r*2)),
                    with: .color(Color(hex: color).opacity(opacity)))
    }

    func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Int) {
        canvas.fill(Path(CGRect(x:x, y:y, width:width, height:height)), with: .color(Color(hex: color)))
    }

    func glow(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Int, _ opacity: Double) {
        canvas.fill(Path(ellipseIn: CGRect(x:x-r, y:y-r, width:r*2, height:r*2)),
                    with: .radialGradient(Gradient(colors: [Color(hex: color).opacity(opacity), .clear]),
                                          center: CGPoint(x:x, y:y), startRadius:0, endRadius:r))
    }

    func ridge(_ y: CGFloat, _ height: CGFloat, _ phase: CGFloat, _ color: Int) {
        var edge: [Point] = []
        for a in stride(from: CGFloat(-10), through: w+12, by: 6) {
            let f = (a - w) / 76 + phase
            let dy = sin(f) * 0.7 + cos(f * 2.1) * 0.3 + sin(f * 3.2) * 0.15
            edge.append((a, y + height * dy))
        }
        shape(edge + [(w+10, 170), (-10, 170)], color)
    }

    func draw() {
        if month == 12 { northPole(); return }
        canvas.fill(Path(CGRect(x:0, y:0, width:w, height:170)),
                    with: .linearGradient(Gradient(colors: [Color(hex: 0x030614), Color(hex: c[0])]),
                                          startPoint: .zero, endPoint: CGPoint(x:0, y:144)))
        for i in 0..<Int(w/8) {
            let a = CGFloat((i * 293 + month * 29) % max(1, Int(w)))
            let b = CGFloat(6 + (i * 53 + i * i + month) % 90)
            dot(a, b, i % 4 == 0 ? 1.1 : 0.65, snow, 0.82)
            if i % 13 == 0 {
                stroke([(a-3,b), (a+3,b)],snow,0.75)
                stroke([(a,b-3), (a,b+3)],snow,0.75)
            }
        }
        let moon = month == 10 ? x-33 : x - min(0.145*w, 127)
        let radius: CGFloat = month == 10 ? 34 : 19
        if month != 7 {
            glow(moon, 45, 85, c[4], 0.24)
            dot(moon, 45, radius, c[4])
            if [3,5,8].contains(month) {
                dot(moon+7, 41, 17, 0x272849)
            }
        }
        let phase = CGFloat(month) * 0.93
        ridge(98, 21, phase, c[1])
        ridge(118, 17, phase + 2, c[2])
        switch month {
        case 1:
            for i in 0..<3 {
                var ribbon: [Point] = []
                for a in stride(from: CGFloat(0), through:w+4, by:4) {
                    let b = 38 + CGFloat(i) * 7 + 13 * sin(a/60) + 7 * cos(a/29)
                    ribbon.append((a, b))
                    stroke([(a,b), (a+9,b-32)],0x6FFED2,4,0.09)
                }
                stroke(ribbon, 0x7CFFE2, 2, 0.3)
            }
            for a in stride(from: w, through: -90, by: -148) {
                let top = 43 + 17 * sin(a/42)
                shape([(a-117,128), (a,top), (a+100,128)],0x2B476A)
                shape([(a,top), (a+100,128), (a+19,117)],0x142D49)
                shape([(a-40,top+29), (a,top), (a+32,top+26), (a+6,top+15),
                       (a-4,top+24), (a-12,top+17)],snow,0.78)
            }
            ridge(134,13,1,c[3])
            forest(at: 153, height: 47)
        case 2:
            ridge(143,12,1,c[3])
            for a in stride(from:w, through: 0, by:-63) {
                rect(a-63,96,63,9,midnight)
                rect(a-6,102,12,68,midnight)
                var arch = Path()
                arch.addArc(center:.init(x:a-31,y:133),radius:29,startAngle:.degrees(180),endAngle:.zero,clockwise:false)
                canvas.stroke(arch, with:.color(Color(hex:midnight)), lineWidth:9)
            }
            for i in 0..<4 {
                let a = x - CGFloat(i) * 40
                rect(a,78,38,18,0xAE5061)
                rect(a,76,38,4,midnight)
                for j in 0..<4 { rect(a+4+CGFloat(j)*8,82,5,6,gold) }
            }
            rect(x+39,78,28,18,midnight)
            rect(x+53,69,7,13,midnight)
            dot(x+65,85,3,gold)
            for i in 0...3 {
                let a = x+54-CGFloat(i)*19
                let b = 62-CGFloat(i)*12
                let r = CGFloat(i)*2+4
                let red = 0xF7769B
                glow(a,b,2.5*r,red,0.42)
                dot(a-r*0.43,b,r*0.58,red)
                dot(a+r*0.43,b,r*0.58,red)
                shape([(a-r,b),(a+r,b),(a+r*0.85,b+r*0.4),(a,b+r*1.32),(a-r*0.85,b+r*0.4)],red)
            }
        case 3:
            for (a,h) in [(x-136,CGFloat(52)), (x,CGFloat(87))] {
                shape([(a-18,133),(a-9,133-h),(a+9,133-h),(a+18,133)],0xB0B8A6)
                shape([(a-15,136-h),(a,118-h),(a+15,136-h)],midnight)
                rect(a-4,113,8,19,c[3])
                for j in 0..<4 {
                    let t = CGFloat(j) * .pi/2 + 0.42
                    let end = (a + cos(t)*h*0.51, 141-h + sin(t)*h*0.51)
                    stroke([(a,141-h),end],midnight,3)
                    stroke([(a+cos(t)*h*0.19,141-h+sin(t)*h*0.19),end],midnight,h/10)
                }
                dot(a,141-h,4,gold)
            }
            ridge(140,14,0.7,c[3])
            for i in 0...Int(w/34) {
                let a = w-16-CGFloat(i)*34
                let b = CGFloat(136+(i*17)%26)
                let r = CGFloat(5+i%4)
                let green = [0x268166,0x4EA966,0x77BD79][i%3]
                stroke([(a-6,b+19),(a,b)],green,2)
                dot(a-r,b,r,green)
                dot(a+r,b,r,green)
                dot(a,b-r*1.23,r,green)
                stroke([(a,b),(a,b-r*1.43)],0xC8FBC6,1,0.6)
            }
        case 4:
            for i in 0..<3 {
                let y = 107 - CGFloat(i) * 25
                let r = 38 - CGFloat(i) * 6
                rect(x-r*0.56,y,r*1.12,30,0x743C52)
                for j in -1...1 { rect(x+CGFloat(j)*10-3,y+4,6,11,gold) }
                shape([(x-r,y-6),(x-r*0.47,y-9),(x,y-23),(x+r*0.47,y-9),(x+r,y-6),
                       (x+r*1.14,y-10),(x+r*0.82,y+2),(x-r*0.82,y+2),(x-r*1.14,y-10)],midnight)
            }
            stroke([(x,40),(x,22)],midnight,2)
            ridge(140,14,1,c[3])
            blossoms()
        case 5:
            cottage(x,124,1.2)
            ridge(132,11,1.5,c[3])
            for i in 1...Int(w/8) {
                let a = w-CGFloat(i)*8
                let b = CGFloat(115 + (i*19)%46)
                stroke([(a-5,170),(a,b)],0x54888A,1.6)
                for n in 0..<5 {
                    let t = CGFloat(n)*1.257
                    dot(a+cos(t)*4,b+sin(t)*4,3,[0xAF85ED,0xF89EAB,0xFAEAA8][i%3])
                }
                dot(a,b,2,0xFFA644)
            }
        case 6:
            water(moon)
            for (a,h) in [(x-131,CGFloat(37)),(x,CGFloat(84))] {
                let b: CGFloat = h > 50 ? 151 : 128
                shape([(a-h*0.46,b-11),(a+h*0.45,b-11),(a+h*0.32,b),(a-h*0.32,b)],midnight)
                stroke([(a,b-11),(a,b-h)],midnight,2)
                shape([(a-3,b-h),(a-3,b-15),(a-h*0.39,b-15)],0xD5D7FF)
                shape([(a+3,b-h+13),(a+h*0.31,b-15),(a+3,b-15)],0xF09977)
            }
        case 7:
            for (a,b,r,col) in [(x-99,CGFloat(46),CGFloat(39),0xFF5968),(x+19,55,28,0x63A5FF),(x-205,39,23,0xFFFFFF)] {
                glow(a,b,r,col,0.28)
                for j in 0..<22 {
                    let t = CGFloat(j) * .pi / 11
                    let length = j % 2 == 0 ? r : r * 0.7
                    stroke([(a+cos(t)*8,b+sin(t)*8),(a+cos(t)*length,b+sin(t)*length)],col,1.2)
                    dot(a+cos(t)*(length+4),b+sin(t)*(length+4),1.3,col)
                }
            }
            for i in 0...Int(w/24) {
                let a = w-CGFloat(i)*24-24
                let h = CGFloat(45 + (i*31)%55)
                rect(a,170-h,25,h,midnight)
                for j in 0..<Int(h/11)-1 {
                    rect(a+5,176-h+CGFloat(j)*11,4,5,j%3 == 0 ? gold : c[1])
                    rect(a+15,176-h+CGFloat(j)*11,4,5,(i+j)%3 == 0 ? snow : c[2])
                }
            }
        case 8:
            for a in [x-207, x-54, x+50] {
                stroke([(a-34,50),(a+22,13)],snow,1.1,0.6)
                dot(a-34,50,2,snow)
            }
            for a in [x-160, x-42, x+88] {
                shape([(a-71,133),(a-34,93),(a-29,56),(a+9,56),(a+14,72),(a+22,72),
                       (a+28,105),(a+55,133)],0x6F3443)
                shape([(a-9,56),(a+9,56),(a+14,72),(a+22,72),(a+28,105),(a+55,133),(a-9,133)],c[2])
            }
            ridge(135,12,0,c[3])
            for a in [x+19,x-196] {
                stroke([(a,155),(a,68)],midnight,12)
                stroke([(a-20,88),(a-20,105),(a,109),(a+19,95),(a+19,78)],midnight,9)
            }
        case 9:
            for (a,b,r,col) in [(x-154,CGFloat(76),CGFloat(17),0xD87053),(x,45,29,0xEE9962),(x+67,78,12,0xA478B2)] {
                shape([(a-r,b),(a-r*0.22,b+r*1.51),(a+r*0.22,b+r*1.51),(a+r,b)],col)
                dot(a,b,r,col)
                let oval = Path(ellipseIn:CGRect(x:a-r*0.45,y:b-r,width:r*0.9,height:2.3*r))
                canvas.fill(oval,with:.color(Color(hex:0xFCD589)))
                rect(a-r*0.21,b+r*1.64,r*0.42,r*0.32,midnight)
            }
            ridge(135,13,2,c[3])
            for i in 0...Int(w/9) {
                let a = w-CGFloat(i)*9
                let b = CGFloat(121+(i*13)%32)
                let wheat = i%3 == 0 ? 0xF0B561 : 0xAF6A45
                stroke([(a-6,170),(a,b)],wheat,1.3)
                for j in 0...3 {
                    let y = b+CGFloat(j)*4
                    stroke([(a-5,y-3),(a-1,y),(a+2,y-5)],wheat,2.2)
                }
            }
        case 10:
            for (a,h) in [(x-28,CGFloat(45)),(x,CGFloat(81)),(x+26,CGFloat(56))] {
                rect(a-14,134-h,28,h,midnight)
                shape([(a-20,135-h),(a,100-h),(a+20,135-h)],midnight)
                for j in 0...1 { rect(a-8+CGFloat(j)*12,142-h,5,12,gold) }
            }
            for (a,b) in [(x-99,CGFloat(33)),(x-128,52),(x-57,47),(x+48,30)] {
                shape([(a-13,b-4),(a,b),(a+13,b-4),(a+6,b+2),(a+3,b+2),(a,b+7),(a-3,b+2),(a-7,b+2)],midnight)
            }
            ridge(140,17,2,c[3])
            forest(at:166,height:45)
            let a = x+50
            stroke([(a,134),(a+1,125),(a+6,122)],0x78A355,4)
            for j in -1...1 {
                let box = CGRect(x:a+CGFloat(j)*9-12,y:131,width:24,height:31)
                canvas.fill(Path(ellipseIn:box),with:.color(Color(hex:j == 0 ? 0xFF932F : 0xDB6928)))
            }
            for dx in [-9.0,9.0] {
                let eye = a+CGFloat(dx)
                shape([(eye-4,145),(eye,138),(eye+4,145)],midnight)
            }
            shape([(a-13,149),(a-4,151),(a-3,154),(a+2,154),(a+3,151),(a+13,149),(a+5,157),(a-6,157)],midnight)
        case 11:
            water(moon)
            shape([(x,57),(x-206,73),(x-206,25)],0xFFF6D2,0.17)
            shape([(x-18,133),(x-9,63),(x+9,63),(x+18,133)],snow)
            shape([(x-13,90),(x+11,76),(x+13,93),(x-15,106)],0xBE6061)
            rect(x-14,60,28,6,midnight)
            rect(x-8,45,16,15,gold)
            glow(x,54,27,gold,0.62)
            shape([(x-14,46),(x,30),(x+14,46)],midnight)
            shape([(x-93,170),(x-40,127),(x+45,123),(w,146),(w,170)],midnight)
            for i in 0...Int(w/14) {
                let a = w-CGFloat(i)*14
                let b = CGFloat(95+(i*31)%14)
                if abs(a-x) < 28 { continue }
                rect(a-1,b,2,110-b,midnight)
                dot(a,b-4,CGFloat(8+i%6),[0xAE5033,0xD67E42,0x86383B,0xDB994A][i%4])
            }
            for i in 0..<14 {
                let a = w-18-CGFloat(i*39)
                let b = CGFloat(18+(i*31)%64)
                if abs(a-x) > 24 {
                    shape([(a-6,b-3),(a,b-2),(a+3,b+1),(a+6,b+2),(a,b+2)],0xFFAB65)
                }
            }
        default: break
        }
        if [1,2].contains(month) {
            for i in 0..<Int(w/6) {
                dot(CGFloat((i*103)%max(1,Int(w))), CGFloat((i*59)%170), i%3 == 0 ? 1.6 : 0.9,snow,0.72)
            }
        }
    }

    func fir(_ a: CGFloat, _ b: CGFloat, _ h: CGFloat, _ color: Int) {
        stroke([(a,b),(a,b-h*0.91)],color,max(2,h/25))
        for j in 0...3 {
            let top = b-h+CGFloat(j)*h*0.17
            let r = h*(0.1+CGFloat(j)*0.05)
            shape([(a,top),(a-r,top+h*0.38),(a,top+h*0.33),(a+r,top+h*0.38)],color)
        }
    }

    func forest(at b: CGFloat, height h: CGFloat) {
        for i in 0...Int(w/17) {
            let a = w-CGFloat(i)*17
            fir(a,b+8*sin(a/49),h+CGFloat((i*19)%31),c[3])
        }
        if b > 145 { ridge(b-9,12,2,c[3]) }
    }

    func water(_ moon: CGFloat) {
        rect(0,110,w,60,c[3])
        for i in 0..<Int(w/5) {
            let a = CGFloat((i*113)%max(Int(w),1))
            let b = CGFloat(111+(i*19)%59)
            stroke([(a,b),(a+CGFloat(i%14+3),b)],snow,1.2,0.24)
        }
        for i in 0..<14 {
            let b = CGFloat(113+4*i)
            let a = moon + sin(CGFloat(i)*3.7)*14
            stroke([(a-7,b),(a+14,b)],c[4],1.8,0.65)
        }
    }

    func cottage(_ a: CGFloat, _ b: CGFloat, _ scale: CGFloat) {
        func p(_ dx: CGFloat, _ dy: CGFloat) -> Point { (a+dx*scale,b+dy*scale) }
        shape([p(-31,0),p(-31,-25),p(-13,-44),p(31,-24),p(31,0)],0x956972)
        rect(a+14*scale,b-49*scale,7*scale,16*scale,midnight)
        shape([p(-14,-45),p(19,-45),p(38,-23),p(4,-23)],0x462F4B)
        stroke([p(-36,-23),p(-14,-45),p(4,-23),p(38,-23)],snow,3)
        stroke([p(-14,-45),p(19,-45),p(38,-23)],snow,3)
        for j in [9,21] { rect(a+CGFloat(j)*scale,b-18*scale,6*scale,9*scale,gold) }
        rect(a-19*scale,b-20*scale,10*scale,20*scale,midnight)
        glow(a+16*scale,b-13*scale,22*scale,gold,0.36)
    }

    func blossoms() {
        stroke([(w,107),(w-25,59),(w-41,47),(w-59,20)],midnight,5)
        stroke([(w-26,60),(w-49,57),(w-72,45)],midnight,3)
        for i in 0..<48 {
            let a = w-42+sin(CGFloat(i)*4.56)*32
            let b = 42+cos(CGFloat(i)*2.51)*22
            dot(a,b,CGFloat(3+i%4),[0xB55F8F,0xF7A8BD,0xFDD2DB][i%3])
        }
        for i in 0..<21 {
            dot(w-CGFloat(i*14),CGFloat(71+(i*7)%85),1.9,0xFCA4C7,0.9)
        }
    }
}

private extension Panorama {
    func northPole() {
        let sky = Path(CGRect(x: 0, y: 0, width: w, height: 170))
        let twilight = Gradient(colors: [0x091236, 0x193667, 0x635B99, 0xFFAE9E].map(Color.init(hex:)))
        canvas.fill(sky, with: .linearGradient(twilight, startPoint: .zero, endPoint: .init(x: 0, y: 128)))

        // Curved curtains of light fade upward into the polar night.
        for i in 0...1 {
            var edge: [Point] = []
            for a in stride(from: CGFloat(0), through: w + 8, by: 8) {
                let t = a / w * 12 + CGFloat(i) * 1.7
                edge.append((a, 43 + 23 * sin(t) + 9 * sin(2.2 * t)))
            }
            let light = Color(hex: i == 0 ? 0x74FFDC : 0x9890FF)
            let band = path(edge + [(w+8,0), (0,0)])
            canvas.fill(band, with: .linearGradient(Gradient(colors: [light.opacity(0), light.opacity(0.56)]),
                                                    startPoint: .zero, endPoint: .init(x: 0, y: 68)))
        }

        ridge(91, 12, 1, 0x495185)
        ridge(103, 9, 3, 0x6D82AC)
        for i in 0...Int(w/15) {
            let a = CGFloat(i) * 15
            fir(a, 119, CGFloat(19 + (i * 23) % 37), 0x223967)
        }
        ridge(112, 6, 4, 0xA7D6FB)

        // A tall phone header has room above the title. With the status bar
        // off to the side, leave the left half clear for the month and year.
        let tall = compact && w < 940
        let pole = w * (compact ? 0.58 : 0.69)
        if !compact || tall {
            let village = w * (tall ? 0.31 : 0.205)
            glow(village, 86, 120, 0xFFA351, 0.55)
            cottage(village-85, 113, 0.87)
            workshop(village)
            holidayTree(village+89, 123, 87)
            holidayTree(pole+75, 123, 105)
        } else {
            holidayTree(pole+110, 117, 87)
        }
        ridge(124, 7, 1, 0xE5F6FF)
        stripedPost(pole)
        ridge(139, 9, 3, 0x8CB8EB)
        ridge(151, 10, 1, 0x4D78AF)

        // Fixed flake positions keep the snow still when a row is updated.
        for i in 0..<Int(w/4) {
            let a = CGFloat(i * 89 % max(1, Int(w)))
            let b = CGFloat((i * 73 + i * i * 17) % 151)
            let r: CGFloat = i % 7 == 0 ? 2.5 : (i % 3 == 0 ? 1.6 : 0.9)
            dot(a, b, r, 0xFFFFFF, i % 2 == 0 ? 0.67 : 0.94)
        }
        if compact {
            let shade = Gradient(colors: [.clear, Color(hex: midnight).opacity(tall ? 0.63 : 0.47)])
            var layer = canvas
            layer.clipToLayer { mask in
                mask.fill(sky, with: .linearGradient(Gradient(colors: [.white, .clear]),
                                                     startPoint: .init(x: pole-90, y: 0),
                                                     endPoint: .init(x: pole-12, y: 0)))
            }
            layer.fill(sky, with: .linearGradient(shade, startPoint: .init(x: 0, y: tall ? 89 : 12),
                                                  endPoint: .init(x: 0, y: tall ? 122 : 58)))
        }
    }

    func stripedPost(_ a: CGFloat) {
        rect(a-10, 37, 20, 97, 0xFAFCFF)
        for y in stride(from: CGFloat(48), through: 120, by: 24) {
            shape([(a-10,y), (a+10,y-11), (a+10,y+1), (a-10,y+12)], 0xED2545)
        }
        shape([(a+5,39),(a+10,39),(a+10,134),(a+5,134)], 0x481641, 0.35)
        rect(a-13, 36, 26, 7, 0x96263B)
        rect(a-13, 36, 26, 3, gold)
        glow(a, 25, 57, 0xFF9B34, 0.8)
        dot(a, 23, 15, 0xFFAD37)
        dot(a-1, 21, 12, 0xFFEA8B)
        dot(a-5, 17, 5, 0xFFFFED)
        stroke([(a-17,135),(a+17,135)], 0xF6FCFF, 8)
    }

    func holidayTree(_ a: CGFloat, _ base: CGFloat, _ height: CGFloat) {
        let top = base - height
        for tier in 0...3 {
            let y = top + CGFloat(tier) * height * 0.19
            let r = height * (0.16 + CGFloat(tier) * 0.06)
            let b = y + height * 0.4
            shape([(a,y), (a-r,b), (a,b-4), (a+r,b)], 0x073847)
            stroke([(a-r*0.8,b-8), (a,b-14), (a+r*0.8,b-8)], snow, 4)
            for j in 0...tier+1 {
                let u = CGFloat(j) / CGFloat(tier+1)
                let px = a + (u-0.5) * 1.45 * r
                let py = b - 12 - u * 7
                let light = [0xFF4452, 0xFFF187, 0x65F6E2][(j+tier)%3]
                glow(px, py, 9, light, 0.85)
                dot(px, py, 3, light)
            }
        }
        glow(a, top, 28, 0xFFBC46, 0.92)
        shape([(a,top-12), (a+3,top-3), (a+11,top), (a+3,top+3),
               (a,top+11), (a-3,top+3), (a-11,top), (a-3,top-3)], 0xFFF7AA)
    }

    func workshop(_ a: CGFloat) {
        // The snow-covered gable faces the viewer, with a long roof behind it.
        rect(a+23, 31, 13, 30, 0x8C2A48)
        stroke([(a+21,30), (a+38,30)], 0xF2FAFF, 6)
        for i in 0...3 {
            dot(a+29+CGFloat(i)*6, 22-CGFloat(i)*7, CGFloat(5+i), snow, 0.46-Double(i)*0.1)
        }
        rect(a-52, 77, 108, 45, 0x941D3C)
        shape([(a-52,79), (a-19,42), (a+14,79), (a+14,122), (a-52,122)], 0xDD3C49)
        shape([(a-19,42), (a+29,42), (a+63,79), (a+14,79)], 0x85AFDD)
        stroke([(a-19,42), (a+29,42), (a+63,79)], snow, 8)
        stroke([(a-59,79), (a-19,41), (a+18,79), (a+63,79)], 0xFAFDFF, 9)
        dot(a-19, 69, 8, gold)
        glow(a-19, 69, 18, gold, 0.7)
        rect(a-28, 88, 18, 34, 0x38283F)
        rect(a-24, 92, 10, 12, gold)
        for dx in [-42, 3, 25, 45] {
            let x = a + CGFloat(dx)
            glow(x, 97, 21, 0xFFAD3A, 1)
            rect(x-5, 89, 10, 17, 0xFFE697)
            rect(x-5, 95, 10, 2, 0xBD6437)
        }
    }
}
