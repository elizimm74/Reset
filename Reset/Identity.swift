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

    var accent: Color { .ink }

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

// The header travels with its screen. Only the status area needs a
// backdrop once the text starts to scroll underneath the camera.
private struct StatusBackdrop: ViewModifier {
    @State private var scrolled = false

    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content
                .onScrollGeometryChange(for: Bool.self) { geometry in
                    geometry.contentOffset.y + geometry.contentInsets.top > 28
                } action: { _, moved in scrolled = moved }
                .overlay(alignment:.top) {
                    Color.clear.frame(height:0)
                        .background(.thickMaterial,ignoresSafeAreaEdges:.top)
                        .opacity(scrolled ? 1:0)
                        .allowsHitTesting(false)
                }
        } else {
            content
        }
    }
}

extension View {
    func resetScrollSurface() -> some View {
        scrollBounceBehavior(.basedOnSize, axes:.vertical)
            .modifier(StatusBackdrop())
            .background(Color.night.ignoresSafeArea())
    }
}

enum LandscapeFrame {
    case compact, standard, featured, panorama

    var height:CGFloat {
        switch self {
        case .compact: 0.37
        case .standard: 0.45
        case .panorama: 0.70
        case .featured: 0.55
        }
    }

    var textStart:CGFloat {
        switch self {
        case .compact: 0.20
        case .standard: 0.27
        case .featured,.panorama: 0.30
        }
    }
}

// Crop a strip of sky on dense pages, or zoom the scene on a featured page.
// Keeping the aspect ratio of the artwork intact keeps every moon round.
struct LandscapeArt: View {
    let scene: Landscape
    var framing: LandscapeFrame = .standard
    var animated = true
    var artwork:String? = nil
    var body: some View {
        Color.clear.aspectRatio(1 / framing.height,contentMode:.fit)
            .overlay(alignment:.center) {
                Image(artwork ?? scene.rawValue).resizable().scaledToFill()
                    .overlay(alignment:.top) {
                        if animated {
                            GeometryReader { proxy in
                                NightSky().frame(height:proxy.size.height*0.235)
                            }
                        }
                    }
            }
            // Keep the upper part of the illustration visible behind the status bar.
            .padding(.top,animated ? 60:0).clipped().padding(.top,animated ? -60:0)
            .background(alignment:.top) {
                if animated {
                    // This extension travels with the artwork during a pull down.
                    GeometryReader { proxy in
                        scene.sky.frame(height:proxy.size.width)
                            .offset(y: -proxy.size.width)
                    }
                }
            }
            .saturation(0.46).allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct WelcomePoster: View {
    let compact: Bool
    var body: some View {
        VStack(spacing:0) {
            LandscapeArt(scene:.dusk,framing:.panorama,artwork:"BatterySky")
                .overlay(alignment:.top){Mark(size:29).padding(.top,8)}
                .overlay {DailyBattery(expression:.wink,progress:0.5,scale:0.94)}
            VStack(spacing:-3) {
                Text("Less scrolling.")
                Text("More living.")
            }
            .font(.display(compact ? 38:46)).tracking(-1.25)
            .lineLimit(1).minimumScaleFactor(0.68).padding(.horizontal,16)
            .padding(.top,compact ? -32:-48)
            .accessibilityElement(children:.combine)
        }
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

enum BatteryExpression: Equatable {
    case smile, sleepy, calm, curious, focused, wink, surprised, love, starry, cheering
}

/// A numbered battery represents the day. The smaller, face-only version
/// represents setup progress without changing the user's daily score.
struct DailyBattery: View {
    let score:Int?
    let expression:BatteryExpression
    let progress:CGFloat
    let scale:CGFloat
    private var width:CGFloat { score == nil ? 150:205 }

    init(score:Int) {
        self.score = score
        expression = score == 100 ? .cheering:.smile
        progress = CGFloat(score)/100
        scale = 1
    }

    init(expression:BatteryExpression,progress:CGFloat,scale:CGFloat) {
        score = nil
        self.expression = expression
        self.progress = progress
        self.scale = scale
    }
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var blinking = false
    @State private var raised = false
    @State private var cheering = false

    private let ink = Color(rgb:0x201c33)
    private let shell = RoundedRectangle(cornerRadius:29,style:.continuous)
    private let window = RoundedRectangle(cornerRadius:22,style:.continuous)

    var body: some View {
        ZStack {
            ForEach([-1,1],id:\.self) { side in
                let sign = CGFloat(side)
                Image(systemName:"sparkle")
                    .font(.system(size:side < 0 ? 16:20))
                    .foregroundStyle(.white)
                    .scaleEffect(cheering ? 1.4 : raised ? 1:0.78)
                    .offset(x:sign*(width/2+30),y:sign * -22)
                Circle().fill(.white).frame(width:4,height:4)
                    .offset(x:sign*(width/2+17),y:sign * -38)
                Capsule().fill(ink).frame(width:20,height:25)
                    .overlay(Capsule().fill(Color(rgb:0xe9e6fc)).padding(3))
                    .rotationEffect(.degrees(sign * (cheering ? -34:12)))
                    .offset(x:sign*width/4,y:raised ? 51:48)
            }
            RoundedRectangle(cornerRadius:9).fill(Color(rgb:0xd0cbe6))
                .frame(width:21,height:42)
                .overlay(RoundedRectangle(cornerRadius:9).stroke(ink,lineWidth:3))
                .offset(x:width/2+2)
            shell.fill(ink).frame(width:width+6,height:101).offset(y:4)
            shell.fill(Color(rgb:0xc5bedf)).frame(width:width,height:96).offset(y:3)
            shell.fill(.white).frame(width:width,height:94)
            ZStack(alignment:.leading) {
                Color(rgb:0xe6e3f4)
                Color(rgb:0x95e8c7)
                    .frame(width:(width-14)*progress)
                    .animation(still ? nil:.smooth(duration:0.6),value:progress)
            }.frame(width:width-14,height:80).clipShape(window)
            .overlay(window.stroke(ink.opacity(0.14),lineWidth:1.5))
            .overlay(alignment:.topLeading) {
                HStack(spacing:4) {
                    Capsule().frame(width:25,height:4)
                    Circle().frame(width:4,height:4)
                }.foregroundStyle(.white.opacity(0.85)).offset(x:16,y:7)
            }
            BatteryFace(expression:expression,blinking:blinking)
                .id(expression)
                .transition(still ? .identity:.scale(scale:0.72).combined(with:.opacity))
                .scaleEffect(score == nil ? 1.55:1)
                .offset(x:score == nil ? 0:-55)
                .animation(still ? nil:.snappy(duration:0.24),value:expression)
            if let score {
                Text("\(score)%").font(.display(42)).tracking(-1.7)
                    .foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.55)
                    .frame(width:104).offset(x:33)
                    .contentTransition(.numericText())
                    .animation(still ? nil:.snappy,value:score)
            }
        }
        .frame(width:width+79,height:124)
        .offset(x:-4)
        .scaleEffect(cheering && !still ? 1.05:1)
        .rotationEffect(.degrees(still ? 0 : cheering ? -5 : expression == .curious ? 5 : expression == .sleepy ? -5:0))
        .offset(y:still ? 0:cheering ? -7 : raised ? -3:2)
        .scaleEffect(scale)
        .frame(width:(width+79)*scale,height:124*scale)
        .accessibilityHidden(true)
        .task(id:still) {
            raised = false
            blinking = false
            guard !still else {return}
            withAnimation(.easeInOut(duration:1.6).repeatForever()) {raised = true}
            do {
                while !Task.isCancelled {
                    try await Task.sleep(for:.seconds(3.7))
                    withAnimation(.linear(duration:0.07)) {blinking = true}
                    try await Task.sleep(for:.milliseconds(150))
                    withAnimation(.linear(duration:0.08)) {blinking = false}
                }
            } catch {blinking = false}
        }
        .onChange(of:expression) { bounce() }
        .onChange(of:score) { old,new in
            if let old,let new,new > old {bounce()}
        }
    }

    private func bounce() {
        guard !still else {return}
        withAnimation(.spring(duration:0.2)) {cheering = true}
            completion: {withAnimation(.spring(duration:0.38,bounce:0.45)) {cheering = false}}
    }
}

private struct BatteryFace:View {
    let expression:BatteryExpression
    let blinking:Bool
    private let ink = Color(rgb:0x201c33)

    var body:some View {
        ZStack {
            ForEach([-1,1],id:\.self) { side in
                let sign = CGFloat(side)
                eye(side)
                    .frame(width:14,height:17)
                    .offset(x:sign*17,y:-3)
                Ellipse().fill(Color(rgb:0xff9eac)).frame(width:12,height:6)
                    .offset(x:sign*23,y:9)
            }
            mouth.frame(width:15,height:10).offset(y:9)
        }.frame(width:60,height:38).foregroundStyle(ink)
    }

    @ViewBuilder private func eye(_ side:Int) -> some View {
        let wink = expression == .wink && side == 1
        if expression == .love || expression == .starry {
            Image(systemName:expression == .love ? "heart.fill":"star.fill")
                .font(.system(size:16,weight:.bold))
                .foregroundStyle(expression == .love ? Color(rgb:0xbe4468):ink)
        } else if expression == .cheering || wink || expression == .calm || expression == .sleepy {
            let closed = expression == .calm || expression == .sleepy
            Path { path in
                path.move(to:CGPoint(x:1,y:9))
                path.addQuadCurve(to:CGPoint(x:13,y:9),control:CGPoint(x:7,y:closed ? 16 : -2))
            }.stroke(ink,style:StrokeStyle(lineWidth:3.6,lineCap:.round))
        } else {
            ZStack {
                Capsule().fill(ink).frame(width:10,height:expression == .focused ? 11:16)
                    .overlay(alignment:.topLeading) {
                        Circle().fill(.white).frame(width:3,height:3).padding(2)
                    }.scaleEffect(y:blinking ? 0.13:1)
                if expression == .focused || (expression == .curious && side == -1) {
                    Capsule().frame(width:14,height:3.3)
                        .rotationEffect(.degrees(Double(side)*(expression == .curious ? 16:-22)))
                        .offset(y:expression == .curious ? -12 : -8)
                }
            }
        }
    }

    @ViewBuilder private var mouth:some View {
        switch expression {
        case .sleepy,.surprised:
            Ellipse().frame(width:expression == .sleepy ? 7:10,height:expression == .sleepy ? 7:12)
        case .starry,.cheering:
            UnevenRoundedRectangle(topLeadingRadius:2,bottomLeadingRadius:8,bottomTrailingRadius:8,topTrailingRadius:2)
                .fill(ink).overlay(alignment:.bottom){Capsule().fill(Color(rgb:0xff9eac)).frame(width:8,height:3)}
        default:
            Path { path in
                path.move(to:CGPoint(x:0,y:0))
                path.addQuadCurve(to:CGPoint(x:15,y:expression == .focused ? -3:0),control:CGPoint(x:7.5,y:expression == .focused ? 5:10))
            }.stroke(ink,style:StrokeStyle(lineWidth:3.2,lineCap:.round))
        }
    }
}
