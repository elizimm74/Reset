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
            LandscapeArt(scene:.dusk,framing:.panorama)
                .overlay(alignment:.top){Mark(size:28).padding(.top,16)}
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
