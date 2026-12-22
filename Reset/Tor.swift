import SwiftUI

/// Tor, a small mountain. A low charge is grey and slumped. A full one is gold, in bloom and flying a flag.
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

private struct TorDrawing:View, Animatable {
    var charge:Double
    let time:Double
    let sinceHop:Double
    var animatableData:Double {
        get {charge}
        set {charge = newValue}
    }

    private static func tone(_ low:Int,_ middle:Int,_ high:Int,_ m:Double) -> Color {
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
    private func mountain(_ s:Double) -> Path {
        let corners = [(-0.52,0.0),(-0.33,-0.42),(-0.12,-0.88),(0.05,-0.88),(0.2,-0.6),(0.3,-0.64),(0.42,-0.36),(0.52,0.0)]
            .map{CGPoint(x:$0.0*s,y:$0.1*s)}
        return Path { path in
            path.move(to:.zero)
            for i in corners.indices {
                path.addArc(tangent1End:corners[i],tangent2End:i+1 < corners.count ? corners[i+1]:.zero,radius:s*0.08)
            }
            path.closeSubpath()
        }
    }

    var body:some View {
        Canvas { context,size in draw(context,size) }
    }

    private func draw(_ canvas:GraphicsContext,_ size:CGSize) {
        var c = canvas
        let s = size.width/1.3, m = charge
        let ink = GraphicsContext.Shading.color(Color.ink)
        let hopping = sinceHop >= 0 && sinceHop < 0.7
        let lift = hopping ? abs(sin(sinceHop/0.7*Double.pi*2))*s*0.16*(1-sinceHop/0.7):0
        let breath = sin(time/0.62)*0.012*(1+m)
        func pen(_ width:Double) -> StrokeStyle {StrokeStyle(lineWidth:s*width,lineCap:.round,lineJoin:.round)}

        c.translateBy(x:size.width/2,y:size.height-s*0.02-lift)
        for d in [-1.0,1.0] {
            c.stroke(line([(d*s*0.14,-s*0.16),(d*s*0.14,-s*0.02),(d*s*0.14+s*0.05,-s*0.02)]),with:ink,style:pen(0.06))
        }
        c.translateBy(x:0,y:-s*0.12)
        c.scaleBy(x:1.07-0.07*m-breath,y:0.84+0.16*m+breath)

        // Arms go up at a full charge.
        let raised = m > 0.92
        let arm = raised ? -0.3:0.1-m*0.12, wave = raised ? sin(time/0.16)*0.05:0
        let shade = Self.tone(0x7e82a8,0xdf6757,0xf29a1f,m)
        for d in [-1.0,1.0] {
            c.stroke(line([(d*s*0.38,-s*0.27),(d*s*0.57,s*(-0.27+arm+wave*d))]),with:.color(shade),style:pen(0.085))
        }

        let shape = mountain(s)
        c.stroke(shape,with:.color(.white),style:pen(0.055))
        let gradient = Gradient(colors:[Self.tone(0x9a9dc0,0xff9a7d,0xffd04a,m),Self.tone(0x7e82a8,0xe8705d,0xff9f2e,m)])
        c.fill(shape,with:.linearGradient(gradient,startPoint:CGPoint(x:0,y:-s*0.9),endPoint:.zero))

        var inside = c
        inside.clip(to:shape)
        var side = line([(s*0.05,-s),(s*0.24,-s*0.5),(s*0.16,0),(s*0.6,0),(s*0.6,-s)])
        side.closeSubpath()
        inside.fill(side,with:.color(Color.ink.opacity(0.07)))
        let snowline = [(-0.5,-1.0),(-0.3,-0.58),(-0.2,-0.66),(-0.11,-0.57+(1-m)*0.05),(-0.02,-0.67),(0.07,-0.59),(0.16,-0.68),(0.3,-0.58),(0.3,-1.0)]
        var snow = line(snowline.map{($0.0*s,$0.1*s)})
        snow.closeSubpath()
        inside.fill(snow,with:.color(.white))

        // Face
        let blinking = time.truncatingRemainder(dividingBy:3.7) < 0.13
        let eye = -s*0.37, open = s*0.13*(0.45+0.55*m)*(blinking ? 0.12:1)
        for d in [-1.0,1.0] {
            c.fill(block(-s*0.07+d*s*0.24,eye+s*0.07,s*0.1,s*0.05,s*0.02),with:.color(Color(rgb:0xff6f7d).opacity(0.15+0.4*m)))
            let x = -s*0.02+d*s*0.13
            c.fill(block(x-s*0.04,eye-open/2,s*0.08,open,min(s*0.035,open/2)),with:ink)
            if !blinking {
                c.fill(block(x-s*0.005,eye-open*0.36,s*0.028,s*0.028,s*0.008),with:.color(.white))
                if m < 0.45 {
                    c.stroke(line([(x-s*0.05,eye-s*(d < 0 ? 0.075:0.115)),(x+s*0.05,eye-s*(d < 0 ? 0.115:0.075))]),with:ink,style:pen(0.02))
                }
            }
        }
        let lip = eye+s*0.12
        var mouth = Path()
        mouth.move(to:CGPoint(x:-s*0.08,y:lip))
        mouth.addQuadCurve(to:CGPoint(x:s*0.04,y:lip),control:CGPoint(x:-s*0.02,y:lip+(m-0.3)*s*0.22))
        if m > 0.7 {
            mouth.closeSubpath()
            c.fill(mouth,with:ink)
        }
        c.stroke(mouth,with:ink,style:pen(0.024))

        // Flowers open along the way up.
        for (x,y,amount,color) in [(0.29,-0.6,(m-0.4)*5,0xdd4b86),(0.38,-0.42,(m-0.6)*5,0x7c5ce6),(-0.33,-0.4,(m-0.75)*5,0x2f7fe6)] where amount > 0 {
            let k = min(1,amount), petal = s*0.075*k, top = (y-0.1*k)*s
            c.stroke(line([(x*s,y*s),(x*s,top)]),with:.color(.leaf),style:pen(0.018))
            c.fill(block(x*s-petal/2,top-petal*0.7,petal,petal,petal*0.3),with:.color(Color(rgb:color)))
        }
        if m > 0.985 {
            c.stroke(line([(-s*0.03,-s*0.84),(-s*0.03,-s*1.14)]),with:ink,style:pen(0.022))
            var flag = line([(-s*0.03,-s*1.14),(s*0.17,-s*1.07+sin(time/0.24)*s*0.02),(-s*0.03,-s)])
            flag.closeSubpath()
            c.fill(flag,with:.color(.coral))
        }
        if m < 0.3 {
            let fade = min(1,(0.3-m)*8), drift = sin(time/1.4)*s*0.03
            let cloud = GraphicsContext.Shading.color(Color(rgb:0xb9bfd8).opacity(fade))
            c.fill(block(-s*0.24+drift,-s*1.14,s*0.42,s*0.12,s*0.05),with:cloud)
            c.fill(block(-s*0.13+drift,-s*1.22,s*0.22,s*0.14,s*0.05),with:cloud)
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
                    .fill(LinearGradient(colors:[Color(rgb:0xf2694a),Color(rgb:0xffc53d)],startPoint:.leading,endPoint:.trailing))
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
