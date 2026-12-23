import SwiftUI

/// Tor, a battery lying on its side, with a face. The charge fills from left to right
/// and is the day’s number: coral when low, amber halfway, green when full.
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
        .aspectRatio(TorDrawing.width/TorDrawing.height,contentMode:.fit)
        .contentShape(Rectangle())
        .onTapGesture {hop = .now}
        .onChange(of:charge) { old,new in if new > old {hop = .now} }
        .accessibilityElement().accessibilityLabel("Tor").accessibilityValue("\(Int(charge)) percent charged")
    }
}

struct TorDrawing:View, Animatable {
    /// The drawing’s own units. The extra height leaves room for a hop with both arms up.
    static let width = 2.0, height = 1.4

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
        let s = size.width/Self.width, m = charge
        let ink = GraphicsContext.Shading.color(Self.outline), white = GraphicsContext.Shading.color(.white)
        let hopping = sinceHop >= 0 && sinceHop < 0.7
        let lift = hopping ? abs(sin(sinceHop/0.7*Double.pi*2))*s*0.14*(1-sinceHop/0.7):0
        let breath = sin(time/0.62)*0.01*(1+m)
        func pen(_ width:Double) -> StrokeStyle {StrokeStyle(lineWidth:s*width,lineCap:.round,lineJoin:.round)}

        c.translateBy(x:size.width/2,y:size.height-s*0.05-lift)
        // White arms and legs, like the shell, read on every scene.
        for d in [-1.0,1.0] {
            let x = d*s*0.3-s*0.03
            let leg = line([(x,-s*0.16),(x,-s*0.02),(x+d*s*0.06,-s*0.02)])
            c.stroke(leg,with:ink,style:pen(0.12))
            c.stroke(leg,with:white,style:pen(0.07))
        }
        c.translateBy(x:-s*0.03,y:-s*0.12)
        c.scaleBy(x:1.03-0.03*m-breath,y:0.93+0.07*m+breath)

        // Arms rest at the sides and go up at a full charge.
        let raised = m > 0.92
        let wave = raised ? sin(time/0.16)*0.04:0
        for d in [-1.0,1.0] {
            let reach = raised ? line([(d*s*0.57,-s*0.58),(d*s*(0.8+wave),-s*0.86)])
                               : line([(d*s*0.58,-s*0.15),(d*s*0.79,s*(-0.02-m*0.16))])
            c.stroke(reach,with:ink,style:pen(0.12))
            c.stroke(reach,with:white,style:pen(0.07))
        }

        // Shell, with the cap on the right, and the charge inside.
        c.fill(block(s*0.52,-s*0.53,s*0.21,s*0.32,s*0.07),with:ink)
        c.fill(block(s*0.52,-s*0.505,s*0.185,s*0.27,s*0.05),with:white)
        c.fill(block(-s*0.645,-s*0.765,s*1.29,s*0.79,s*0.21),with:ink)
        c.fill(block(-s*0.62,-s*0.74,s*1.24,s*0.74,s*0.19),with:white)
        let cell = block(-s*0.555,-s*0.675,s*1.11,s*0.61,s*0.13)
        c.fill(cell,with:.color(Color(rgb:0xdfe2f1)))
        var inside = c
        inside.clip(to:cell)
        // The charge fills from left to right, with a slow ripple on its edge.
        let edge = s*(1.11*m-0.555)
        let swell = m > 0.02 && m < 0.985 ? s*0.016:0
        var surface = [(-s*0.57,-s*0.69)]
        for i in 0...12 {
            let ripple = sin(Double(i)*0.9+time*2.2)*swell
            surface.append((edge+ripple,s*(0.0525*Double(i)-0.69)))
        }
        surface.append((-s*0.57,-s*0.05))
        var fill = line(surface)
        fill.closeSubpath()
        inside.fill(fill,with:.color(Self.tone(m)))
        inside.fill(block(-s*0.47,-s*0.625,s*0.34,s*0.055,s*0.027),with:.color(.white.opacity(0.55)))

        // Face
        let blinking = time.truncatingRemainder(dividingBy:3.7) < 0.13
        let eye = -s*0.4, open = s*0.17*(0.5+0.5*m)*(blinking ? 0.12:1)
        for d in [-1.0,1.0] {
            c.fill(block(-s*0.06+d*s*0.29,eye+s*0.09,s*0.12,s*0.06,s*0.028),with:.color(Color(rgb:0xff5c7a).opacity(0.25+0.35*m)))
            let x = d*s*0.17
            c.fill(block(x-s*0.05,eye-open/2,s*0.1,open,min(s*0.044,open/2)),with:ink)
            if !blinking {
                c.fill(block(x-s*0.005,eye-open*0.36,s*0.035,s*0.035,s*0.011),with:white)
                if m < 0.4 {
                    c.stroke(line([(x-s*0.055,eye-s*(d < 0 ? 0.09:0.135)),(x+s*0.055,eye-s*(d < 0 ? 0.135:0.09))]),with:ink,style:pen(0.024))
                }
            }
        }
        let lip = eye+s*0.13
        var mouth = Path()
        mouth.move(to:CGPoint(x:-s*0.08,y:lip))
        mouth.addQuadCurve(to:CGPoint(x:s*0.08,y:lip),control:CGPoint(x:0,y:lip+(m-0.3)*s*0.24))
        if m > 0.7 {
            mouth.closeSubpath()
            c.fill(mouth,with:ink)
        }
        c.stroke(mouth,with:ink,style:pen(0.028))

        // Two bolts spark at a full charge.
        if m > 0.985 {
            for d in [-1.0,1.0] {
                let x = d*s*0.3, y = -s*(0.98+0.03*sin(time/0.2+d)), k = s*0.12
                var bolt = line([(x+k*0.25,y-k),(x-k*0.5,y+k*0.15),(x-k*0.05,y+k*0.15),(x-k*0.25,y+k),(x+k*0.5,y-k*0.2),(x+k*0.05,y-k*0.2)])
                bolt.closeSubpath()
                c.stroke(bolt,with:ink,style:pen(0.05))
                c.fill(bolt,with:.color(Color(rgb:0xffc53d)))
            }
        }
    }
}

/// The number and one short line. Tor sits above it and is the bar.
struct ChargeMeter:View {
    let level:Int
    var note:String? = nil
    var body:some View {
        VStack(spacing:8) {
            Text("\(level)%").font(.display(58)).tracking(-2).monospacedDigit()
                .contentTransition(.numericText(value:Double(level)))
                .accessibilityIdentifier("charge")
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
