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
        case .dusk: .pair(0xcfc4ff,0x322052)
        case .dawn: .pair(0xffd3c4,0x60294f)
        case .glacier: .pair(0xbfe6ff,0x164165)
        case .lake: .pair(0xc4f0e6,0x0b403e)
        case .summit: .pair(0xdcd2ff,0x392761)
        case .coast: .pair(0xc6dcff,0x1c285d)
        case .forest: .pair(0xd9f3cf,0x233f36)
        case .bloom: .pair(0xffd2ee,0x502553)
        }
    }

    var accent: Color {
        switch self {
        case .dawn: .coral
        case .lake,.forest: .leaf
        default: .violet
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

// The sky and its illustration share a single flat color at their seam.
extension View {
    func landscapeTop(_ scene: Landscape) -> some View {
        background(alignment:.top) {
            scene.sky.ignoresSafeArea(edges:.top).frame(height:2)
        }
        .background(Color.paper)
        .overlay(alignment:.bottom) {
            // Glass bars need the page moving behind them. Older bars get a clean edge.
            if #unavailable(iOS 26.0) {
                Color.paper.ignoresSafeArea(edges:.bottom).frame(height:1).allowsHitTesting(false)
            }
        }
    }
}

enum LandscapeFrame {
    case compact, standard, featured

    // How much of the artwork to show, as fractions of its width. Every scene ends on the page color.
    var top:CGFloat {
        switch self {
        case .compact: 0.19
        case .standard: 0.125
        case .featured: 0.05
        }
    }
    static let bottom:CGFloat = 0.615
    var height:CGFloat {Self.bottom-top}
}

struct LandscapeArt: View {
    let scene: Landscape
    var framing: LandscapeFrame = .standard
    var tor:Double? = nil
    var body: some View {
        Color.clear.aspectRatio(1 / framing.height,contentMode:.fit)
            .overlay {
                GeometryReader { g in
                    let w = g.size.width
                    Image(scene.rawValue).resizable().frame(width:w,height:w*0.7).offset(y:-framing.top*w)
                        .accessibilityHidden(true).allowsHitTesting(false)
                }.clipped()
            }
            .overlay(alignment:.bottom) {
                if let tor {
                    GeometryReader { g in
                        let height = g.size.width*0.45
                        // Tor’s feet rest on the last hill in the middle of the scene.
                        Tor(charge:tor).frame(height:height)
                            .position(x:g.size.width/2,y:g.size.height-g.size.width*0.02-height/2)
                    }
                }
            }
    }
}

struct WelcomePoster: View {
    let compact: Bool
    var body: some View {
        VStack(spacing:0) {
            Mark(size:30).padding(.top,compact ? 10:22).padding(.bottom,compact ? 0:12)
                .frame(maxWidth:.infinity).background(Landscape.dusk.sky.ignoresSafeArea(edges:.top))
            LandscapeArt(scene:.dusk,framing:compact ? .standard:.featured,tor:60)
            VStack(spacing:-3) {
                Text("Less scrolling.")
                Text("More living.").foregroundStyle(Color.violet)
            }
            .font(.display(compact ? 38:46)).tracking(-1.25)
            .lineLimit(1).minimumScaleFactor(0.68).padding(.horizontal,16).padding(.top,14)
            .accessibilityElement(children:.combine)
        }
    }
}
