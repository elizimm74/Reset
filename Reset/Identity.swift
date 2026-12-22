import SwiftUI

enum ResetType {
    static let family = "BricolageGrotesque-96ptExtraBold"
    static let families = ["bricolagegrotesque": family]

    @MainActor static func register() {
        for file in families.keys {
            if let url = Bundle.main.url(forResource: file, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
        if let font = UIFont(name:face(.bold),size:11) {
            for state in [UIControl.State.normal, .selected] {
                UITabBarItem.appearance().setTitleTextAttributes([.font:font],for:state)
            }
        }
    }

    // Named instances in the same variable font as the mountain titles.
    static func face(_ weight: Font.Weight) -> String {
        switch weight {
        case .bold: family + "_Bold"
        case .semibold: family + "_SemiBold"
        case .medium: family + "_Medium"
        default: family + "_Regular"
        }
    }
}

extension Font {
    static func display(_ size: CGFloat) -> Font {
        .custom(ResetType.family, size:size, relativeTo:.title2)
    }

    static func label(_ size: CGFloat, _ weight: Weight = .medium) -> Font {
        .custom(ResetType.face(weight), size:size, relativeTo:size < 14 ? .caption : .body)
    }
}

extension Color {
    init(rgb: Int) {
        self.init(red:Double(rgb >> 16)/255, green:Double((rgb >> 8) & 255)/255, blue:Double(rgb & 255)/255)
    }
}

enum Landscape: String, CaseIterable {
    case dusk = "Dusk", dawn = "Dawn", glacier = "Noon", lake = "Tarn"
    case summit = "Ridge", coast = "Coast", forest = "Grove", bloom = "BloomSky"

    // Match the flat top edge of each illustrated asset under the status bar.
    var sky: Color {
        switch self {
        case .dusk: Color(rgb:0x322052)
        case .dawn: Color(rgb:0x60294f)
        case .glacier: Color(rgb:0x164165)
        case .lake: Color(rgb:0x0b403e)
        case .summit: Color(rgb:0x392761)
        case .coast: Color(rgb:0x1c285d)
        case .forest: Color(rgb:0x233f36)
        case .bloom: Color(rgb:0x502553)
        }
    }

    var accent: Color {
        switch self {
        case .dusk,.summit: .violet
        case .dawn: Color(rgb:0xffacce)
        case .glacier: .blueInk
        case .lake: .leaf
        case .coast: Color(rgb:0xaabdff)
        case .forest: Color(rgb:0xc2f69a)
        case .bloom: Color(rgb:0xffaaed)
        }
    }

    static func forSession(_ slot:Int?) -> Landscape {
        switch slot {
        case 0: .dawn
        case 1: .glacier
        case 2: .lake
        default: .dusk
        }
    }

    static func forMood(_ mood:Int?) -> Landscape {
        switch mood {
        case 0: .dusk
        case 1: .glacier
        case 2: .lake
        case 3: .forest
        case 4: .bloom
        default: .coast
        }
    }
}

private struct SceneKey: EnvironmentKey {
    static let defaultValue = Landscape.lake
}
extension EnvironmentValues {
    var landscapeScene: Landscape {
        get { self[SceneKey.self] }
        set { self[SceneKey.self] = newValue }
    }
}

struct NightSky: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shining = false
    var body: some View {
        Canvas { context, size in
            for (x,y,length) in [(0.11,0.53,5.0),(0.83,0.65,4.0),(0.73,0.15,3.0),(0.31,0.22,2.0),(0.94,0.28,2.0)] {
                var star = Path()
                let center = CGPoint(x:x*size.width,y:y*size.height)
                star.move(to: CGPoint(x:center.x,y:center.y-length))
                for (dx,dy) in [(0.68,0.0),(0.0,1.0),(-0.68,0.0),(0.0,-1.0)] {
                    star.addQuadCurve(to: CGPoint(x:center.x+dx*length,y:center.y+dy*length), control:center)
                }
                context.fill(star,with:.color(.white))
            }
        }
        .opacity(shining || still ? 0.95 : 0.42)
        .onAppear {
            if !still { withAnimation(.easeInOut(duration:2.6).repeatForever()) { shining = true } }
        }
        .accessibilityHidden(true).allowsHitTesting(false)
    }
}

// The sky and its illustration share a single flat color at their seam.
extension View {
    func landscapeTop(_ scene: Landscape, saturation:Double = 1) -> some View {
        background(alignment:.top) {
            scene.sky.saturation(saturation).ignoresSafeArea(edges:.top).frame(height:2)
        }
        .background(Color.night)
        .overlay(alignment:.bottom) {
            Color.night.ignoresSafeArea(edges:.bottom).frame(height:1).allowsHitTesting(false)
        }
    }
}

enum LandscapeFrame {
    case compact, standard, featured

    var height:CGFloat {
        switch self {
        case .compact: 0.37
        case .standard: 0.45
        case .featured: 0.55
        }
    }

    var textStart:CGFloat {
        switch self {
        case .compact: 0.20
        case .standard: 0.27
        case .featured: 0.30
        }
    }
}

// Crop a strip of sky on dense pages, or zoom the scene on a featured page.
// Keeping the aspect ratio of the artwork intact keeps every moon round.
struct LandscapeArt: View {
    let scene: Landscape
    var framing: LandscapeFrame = .standard
    var animated = true
    var body: some View {
        Color.clear.aspectRatio(1 / framing.height,contentMode:.fit)
            .overlay(alignment:.center) {
                Image(scene.rawValue).resizable().scaledToFill()
                    .overlay(alignment:.top) {
                        if animated {
                            GeometryReader { proxy in
                                NightSky().frame(height:proxy.size.height*0.235)
                            }
                        }
                    }
            }.clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct WelcomePoster: View {
    let compact: Bool
    var body: some View {
        VStack(spacing:0) {
            ZStack(alignment:.top) {
                Valley()
                VStack(spacing:compact ? 12:24) {
                    Mark(size:31)
                    ScoreMoon(profile:Profile(),done:lit)
                }.padding(.top,14)
            }.frame(height:compact ? 245:302)
            VStack(spacing:-5) {
                Text("Less scrolling.")
                Text("More living.").foregroundStyle(Color.violet)
            }.font(.display(compact ? 40:49)).tracking(-1.6)
                .lineLimit(1).minimumScaleFactor(0.68).padding(.horizontal,16)
                .accessibilityElement(children:.combine)
        }.task {
            guard !still else {lit = [0,1,2];return}
            for i in 0..<3 {
                do {try await Task.sleep(for:.milliseconds(580))} catch {return}
                lit.insert(i)
            }
        }
    }
    @State private var lit:Set<Int> = []
    @Environment(\.accessibilityReduceMotion) private var still
}

// A flat cut-paper valley with a clear opening for the score or timer.
struct Valley: View {
    var sky:Color = Landscape.dusk.sky
    var ridges = [0x9176ce,0x6860b4,0x424080,0x242448,0x16172b,0x0d0e13]
    var body:some View {
        Canvas { context,size in
            let w = size.width, h = size.height
            func noise(_ seed:Int)->Double {
                let v = sin(Double(seed)*341.42)*8543.234
                return v-floor(v)
            }
            for i in 0..<105 {
                let x = noise(i)*w, y = noise(i+520)*h*0.8
                let r = noise(i+150)*0.85+0.25
                context.fill(Path(ellipseIn:CGRect(x:x,y:y,width:r*2,height:r*2)),with:.color(.white.opacity(0.25+noise(i+390)*0.6)))
            }
            for (j,color) in ridges.enumerated() {
                let phase = Double(j)*5.14
                var path = Path()
                path.move(to:CGPoint(x:0,y:h))
                for k in 0...400 {
                    let t = Double(k)/400
                    let side = abs(t-0.5)*2
                    let waves = sin(t*15+phase)*0.038 + sin(t*33+phase)*0.017 + sin(t*77+phase)*0.007
                    let y = h*(0.74+Double(j)*0.05-side*side*0.32+waves+noise(j*400+k)*0.012)
                    let x = t*w
                    path.addLine(to:CGPoint(x:x,y:y))
                    if j >= 3 && k%2 == 0 {
                        let length = (0.4+noise(k+j)*1.2)*Double(j-2)*(1+side*side*6)
                        path.addLine(to:CGPoint(x:x+1,y:y-length))
                        path.addLine(to:CGPoint(x:x+2,y:y+1))
                    }
                }
                path.addLine(to:CGPoint(x:w,y:h))
                path.closeSubpath()
                context.fill(path,with:.color(Color(rgb:color)))
            }
        }.background(sky).overlay(alignment:.top){NightSky().frame(height:120)}
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}

extension Profile {
    // Allocate rounding differences by cumulative planned time, so the labels always add up to 100.
    var shares:[Int] {
        var elapsed = 0
        func percent(_ n:Int)->Int {Int((100*Double(n)/Double(max(1,minutes))).rounded())}
        return lengths.map { length in
            let start = percent(elapsed)
            elapsed += length
            return percent(elapsed)-start
        }
    }
}

struct ScoreMoon: View {
    var profile:Profile
    var done:Set<Int>
    @Environment(\.accessibilityReduceMotion) var still
    var score:Int {done.reduce(0){$0+profile.shares[$1]}}
    var body:some View {
        ZStack {
            Circle().fill(Color(rgb:0xece5ff)).padding(12)
            ForEach(0..<3,id:\.self) { slot in
                let start = CGFloat(profile.shares.prefix(slot).reduce(0,+))/100
                let end = start+CGFloat(profile.shares[slot])/100
                Circle().trim(from:start+0.009,to:end-0.009)
                    .stroke(hues[slot].opacity(done.contains(slot) ? 1:0.4),style:StrokeStyle(lineWidth:done.contains(slot) ? 8:5,lineCap:.round))
                    .rotationEffect(.degrees(-90))
            }
            VStack(spacing:0) {
                HStack(alignment:.firstTextBaseline,spacing:1) {
                    Text("\(score)").font(.display(53)).tracking(-2).contentTransition(.numericText())
                    Text("%").font(.display(24))
                }.lineLimit(1).minimumScaleFactor(0.6)
                Text("DAILY RESET").small(10).tracking(1.1)
            }.foregroundStyle(Color(rgb:0x271b46)).padding(.horizontal,21)
        }.frame(width:154,height:154)
            .animation(still ? nil:.spring(duration:0.48),value:score)
            .accessibilityElement(children:.ignore).accessibilityLabel("Daily reset, \(score) percent")
    }
}
