import SwiftUI

/// Tor, a battery with a face. The level inside is the day’s number: coral when low, amber halfway, green when full.
struct Tor:View {
    let charge:Double
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var hop = Date.distantPast

    var body:some View {
        TimelineView(.animation(minimumInterval:1/24,paused:still)) { tick in
            TorDrawing(charge:min(1,max(0,charge/100)),
                       time:still ? 0.9:tick.date.timeIntervalSinceReferenceDate,
                       sinceHop:still ? 9:tick.date.timeIntervalSince(hop))
                .animation(still ? nil:.smooth(duration:0.7),value:charge)
        }
        .aspectRatio(1.3/1.45,contentMode:.fit)
        .contentShape(Rectangle())
        .onTapGesture {hop = .now}
        .onChange(of:charge) { old,new in if new > old {hop = .now} }
        .accessibilityElement().accessibilityLabel("Tor").accessibilityValue("\(Int(charge)) percent charged")
    }
}

struct TorDrawing:View, Animatable {
    var charge:Double
    let time:Double
    let sinceHop:Double
    var animatableData:Double {
        get {charge}
        set {charge = newValue}
    }

    // Tor looks the same on the white pages and the night ones, so these colors never switch.
    private static let outline = Color(rgb:0x1f2547)
    static func tone(_ m:Double) -> Color {
        let (low,middle,high) = (0xff6f61,0xffc53d,0x3fd68a)
        let (a,b,t) = m < 0.5 ? (low,middle,m*2):(middle,high,m*2-1)
        func channel(_ shift:Int) -> Double {
            let x = Double((a >> shift) & 255), y = Double((b >> shift) & 255)
            return (x+(y-x)*t)/255
        }
        return Color(red:channel(16),green:channel(8),blue:channel(0))
    }
    private func block(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ r:Double) -> Path {
        Path(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerRadius:r)
    }
    private func line(_ points:[(Double,Double)]) -> Path {
        Path { path in
            for (i,p) in points.enumerated() {
                let point = CGPoint(x:p.0,y:p.1)
                if i == 0 {path.move(to:point)} else {path.addLine(to:point)}
            }
        }
    }
    var body:some View {
        Canvas { context,size in draw(context,size) }
    }

    private func draw(_ canvas:GraphicsContext,_ size:CGSize) {
        var c = canvas
        let s = size.width/1.3, m = charge
        let ink = GraphicsContext.Shading.color(Self.outline), white = GraphicsContext.Shading.color(.white)
        let hopping = sinceHop >= 0 && sinceHop < 0.7
        let lift = hopping ? abs(sin(sinceHop/0.7*Double.pi*2))*s*0.14*(1-sinceHop/0.7):0
        let breath = sin(time/0.62)*0.01*(1+m)
        func pen(_ width:Double) -> StrokeStyle {StrokeStyle(lineWidth:s*width,lineCap:.round,lineJoin:.round)}

        c.translateBy(x:size.width/2,y:size.height-s*0.05-lift)
        // White arms and legs, like the shell, read on every scene.
        for d in [-1.0,1.0] {
            c.stroke(line([(d*s*0.14,-s*0.16),(d*s*0.14,-s*0.02),(d*s*0.2,-s*0.02)]),with:ink,style:pen(0.12))
            c.stroke(line([(d*s*0.14,-s*0.16),(d*s*0.14,-s*0.02),(d*s*0.2,-s*0.02)]),with:white,style:pen(0.07))
        }
        c.translateBy(x:0,y:-s*0.12)
        c.scaleBy(x:1.04-0.04*m-breath,y:0.93+0.07*m+breath)

        // Arms go up at a full charge.
        let raised = m > 0.92
        let arm = raised ? -0.24:0.13-m*0.14, wave = raised ? sin(time/0.16)*0.04:0
        for d in [-1.0,1.0] {
            let reach = line([(d*s*0.34,-s*0.42),(d*s*0.52,s*(-0.42+arm+wave*d))])
            c.stroke(reach,with:ink,style:pen(0.12))
            c.stroke(reach,with:white,style:pen(0.07))
        }

        // Shell, cap and the charge inside.
        c.fill(block(-s*0.15,-s*1.08,s*0.3,s*0.2,s*0.06),with:ink)
        c.fill(block(-s*0.125,-s*1.055,s*0.25,s*0.2,s*0.045),with:white)
        c.fill(block(-s*0.385,-s*0.985,s*0.77,s*0.985,s*0.2),with:ink)
        c.fill(block(-s*0.36,-s*0.96,s*0.72,s*0.935,s*0.18),with:white)
        let cell = block(-s*0.295,-s*0.895,s*0.59,s*0.805,s*0.12)
        c.fill(cell,with:.color(Color(rgb:0xdfe2f1)))
        var inside = c
        inside.clip(to:cell)
        let tone = Self.tone(m), top = -s*(0.09+0.805*m)
        let swell = m > 0.02 && m < 0.985 ? s*0.016:0
        var surface = [(Double,Double)]()
        for i in 0...12 {
            let ripple = sin(Double(i)*0.9+time*2.2)*swell
            surface.append((s*(0.05*Double(i)-0.3),top+ripple))
        }
        surface.append((s*0.3,0))
        surface.append((-s*0.3,0))
        var fill = line(surface)
        fill.closeSubpath()
        inside.fill(fill,with:.color(tone))
        inside.fill(block(-s*0.235,-s*0.83,s*0.06,s*0.3,s*0.03),with:.color(.white.opacity(0.5)))

        // Face
        let blinking = time.truncatingRemainder(dividingBy:3.7) < 0.13
        let eye = -s*0.52, open = s*0.15*(0.5+0.5*m)*(blinking ? 0.12:1)
        for d in [-1.0,1.0] {
            c.fill(block(-s*0.05+d*s*0.21,eye+s*0.09,s*0.1,s*0.055,s*0.025),with:.color(Color(rgb:0xff5c7a).opacity(0.25+0.35*m)))
            let x = d*s*0.135
            c.fill(block(x-s*0.045,eye-open/2,s*0.09,open,min(s*0.04,open/2)),with:ink)
            if !blinking {
                c.fill(block(x-s*0.005,eye-open*0.36,s*0.032,s*0.032,s*0.01),with:white)
                if m < 0.4 {
                    c.stroke(line([(x-s*0.05,eye-s*(d < 0 ? 0.085:0.125)),(x+s*0.05,eye-s*(d < 0 ? 0.125:0.085))]),with:ink,style:pen(0.022))
                }
            }
        }
        let lip = eye+s*0.13
        var mouth = Path()
        mouth.move(to:CGPoint(x:-s*0.07,y:lip))
        mouth.addQuadCurve(to:CGPoint(x:s*0.07,y:lip),control:CGPoint(x:0,y:lip+(m-0.3)*s*0.24))
        if m > 0.7 {
            mouth.closeSubpath()
            c.fill(mouth,with:ink)
        }
        c.stroke(mouth,with:ink,style:pen(0.026))

        // Two bolts spark at a full charge.
        if m > 0.985 {
            for d in [-1.0,1.0] {
                let x = d*s*0.5, y = -s*(0.9+0.03*sin(time/0.2+d)), k = s*0.13
                var bolt = line([(x+k*0.25,y-k),(x-k*0.5,y+k*0.15),(x-k*0.05,y+k*0.15),(x-k*0.25,y+k),(x+k*0.5,y-k*0.2),(x+k*0.05,y-k*0.2)])
                bolt.closeSubpath()
                c.stroke(bolt,with:ink,style:pen(0.05))
                c.fill(bolt,with:.color(Color(rgb:0xffc53d)))
            }
        }
    }
}

/// The flat bar under Tor.
struct ChargeBar:View {
    let level:Int
    var height:CGFloat = 16
    @Environment(\.accessibilityReduceMotion) private var still
    var body:some View {
        GeometryReader { g in
            ZStack(alignment:.leading) {
                RoundedRectangle(cornerRadius:6).fill(Color.line)
                RoundedRectangle(cornerRadius:6)
                    .fill(TorDrawing.tone(Double(level)/100))
                    .frame(width:g.size.width*CGFloat(level)/100)
            }
        }.frame(height:height).animation(still ? nil:.spring(duration:0.7,bounce:0.25),value:level)
            .accessibilityElement().accessibilityLabel("Tor’s charge").accessibilityValue("\(level) percent")
    }
}

/// The number, the bar and one short line. Used wherever Tor is the subject.
struct ChargeMeter:View {
    let level:Int
    var note:String? = nil
    var body:some View {
        VStack(spacing:8) {
            Text("\(level)%").font(.display(58)).tracking(-2).monospacedDigit()
                .contentTransition(.numericText(value:Double(level)))
                .accessibilityIdentifier("charge")
            ChargeBar(level:level)
            Text(note ?? Charge.mood(level)).font(.label(16)).foregroundStyle(Color.ash)
        }.frame(maxWidth:.infinity)
    }
}

/// A plain progress bar in the scene’s color.
struct Meter:View {
    let value:Double
    var color:Color = .violet
    var height:CGFloat = 10
    var body:some View {
        GeometryReader { g in
            ZStack(alignment:.leading) {
                RoundedRectangle(cornerRadius:4).fill(Color.line)
                RoundedRectangle(cornerRadius:4).fill(color).frame(width:g.size.width*min(1,max(0,value)))
            }
        }.frame(height:height)
    }
}

#Preview("Tor") {
    VStack {
        ForEach([15.0,50,80,100],id:\.self) { Tor(charge:$0).frame(height:150) }
    }
}
