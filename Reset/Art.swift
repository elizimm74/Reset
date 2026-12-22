import SwiftUI

extension Color {
    static let ink = Color(rgb:0x1f2547)
    static let paper = Color.white
    static let panel = Color(rgb:0xf2f3fb)
    static let line = Color(rgb:0xe0e3f0)
    static let ash = Color(rgb:0x5a6283)
    // One main color and two that support it.
    static let violet = Color(rgb:0x6546c9)
    static let coral = Color(rgb:0xc2432b)
    static let leaf = Color(rgb:0x13795b)
    static let mintWash = Color(rgb:0xe4f5ee)
}
let hues: [Color] = [.coral,.violet,.leaf]
let lights: [Color] = hues
struct Mark: View {
    var size = 30.0
    var body: some View {
        HStack(spacing:7) {
            Path { path in
                path.move(to:.init(x:0,y:size*0.84))
                path.addLine(to:.init(x:size*0.4,y:size*0.12))
                path.addLine(to:.init(x:size*0.62,y:size*0.5))
                path.addLine(to:.init(x:size*0.74,y:size*0.36))
                path.addLine(to:.init(x:size,y:size*0.84))
                path.closeSubpath()
            }.fill(Color.violet).frame(width:size,height:size).accessibilityHidden(true)
            Text("Reset").font(.display(size * 0.91)).tracking(-size*0.04)
        }.foregroundStyle(Color.ink)
    }
}
/// Symbols grow with the reader’s text size, like the type beside them.
private struct ScaledIcon:ViewModifier {
    @ScaledMetric private var size:CGFloat
    private let weight:Font.Weight
    init(_ size:CGFloat,_ weight:Font.Weight) {
        _size = ScaledMetric(wrappedValue:size,relativeTo:.body)
        self.weight = weight
    }
    func body(content:Content) -> some View {content.font(.system(size:size,weight:weight))}
}
extension View {
    func icon(_ size:CGFloat,_ weight:Font.Weight = .regular) -> some View {modifier(ScaledIcon(size,weight))}
}
struct Badge: View {
    let icon:String
    var color:Color = .violet
    var side:Double = 31
    var body: some View {
        Image(systemName:icon).icon(side*0.43,.semibold).foregroundStyle(color)
            .frame(width:side,height:side).background(color.opacity(0.09),in:RoundedRectangle(cornerRadius:side*0.32)).accessibilityHidden(true)
    }
}
extension View {
    func small(_ size:Double = 13) -> some View {
        font(.label(size,.bold)).tracking(0.1)
    }
    func headline(_ size: Double = 35) -> some View {
        font(.display(size * 0.81)).tracking(-size*0.017).lineSpacing(1)
    }
    func tile(selected:Bool = false, tint: Color = .violet) -> some View {
        self.padding(.horizontal,16).frame(maxWidth:.infinity,minHeight:44)
            .background(selected ? tint.opacity(0.14) : Color.panel,in:RoundedRectangle(cornerRadius:14))

    }
}
struct Action: View {
    var title: String
    var icon: String = "arrow.right"
    var enabled = true
    let tap: () -> Void
    var body: some View {
        Button(action:tap) {
            HStack(spacing:10) {
                Text(title).font(.label(16,.bold))
                if !icon.isEmpty { Image(systemName:icon).icon(14,.semibold) }
            }.padding(.vertical,8).frame(maxWidth:.infinity,minHeight:52).foregroundStyle(Color.paper)
                .background(Color.violet,in:RoundedRectangle(cornerRadius:15))
        }.accessibilityLabel(title).buttonStyle(Press()).opacity(enabled ? 1:0.35).disabled(!enabled)
    }
}
struct Press: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var still
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed && !still ? 0.92:1)
            .opacity(configuration.isPressed ? 0.74:1)
            .animation(still ? nil:.spring(duration:0.32,bounce:0.52),value:configuration.isPressed)
    }
}

/// A scene, then one short centered title on white.
struct MountainHeader: View {
    let scene: Landscape
    let caption: String
    let title: String
    var framing:LandscapeFrame = .standard
    var tor:Double? = nil
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        VStack(spacing:0) {
            LandscapeArt(scene:scene,framing:framing,tor:tor)
                .id(scene).transition(.opacity)
                .animation(still ? nil:.smooth(duration:0.45),value:scene)
            VStack(spacing:6) {
                Text(caption).small(14).foregroundStyle(scene.accent)
                Text(title).font(.display(framing == .compact ? 26:30)).tracking(-0.7)
                    .fixedSize(horizontal:false,vertical:true).accessibilityAddTraits(.isHeader)
            }.multilineTextAlignment(.center).padding(.horizontal,18).foregroundStyle(Color.ink)
                // The middle of every scene is already white here.
                .padding(.top,tor == nil ? -26:4)
        }.frame(maxWidth:.infinity).background(Color.paper).padding(.bottom,4)
    }
}

/// Small navigation choices use the same type and palette as the scene above.
struct SceneSelector: View {
    let label:String
    let options:[String]
    let scene:Landscape
    @Binding var selection:Int
    @Namespace private var slide
    @Environment(\.accessibilityReduceMotion) private var still

    var body:some View {
        HStack(spacing:0) {
            ForEach(options.indices,id:\.self) { i in
                let selected = selection == i
                Button { selection = i } label: {
                    Text(options[i]).font(.label(14,.bold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(selected ? Color.paper:Color.ash)
                        .padding(.horizontal,5).padding(.vertical,7)
                        .frame(maxWidth:.infinity,minHeight:44)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius:12).fill(scene.accent)
                                    .padding(4).matchedGeometryEffect(id:"current",in:slide)
                            }
                        }
                }.buttonStyle(Press())
                    .accessibilityLabel(options[i]).accessibilityAddTraits(selected ? .isSelected:[])
            }
        }
        .resetGlass(14)
        .animation(still ? nil:.snappy(duration:0.28),value:selection)
        .accessibilityElement(children:.contain).accessibilityLabel(label)
        .sensoryFeedback(.selection,trigger:selection)
    }
}

extension View {
    @ViewBuilder func resetGlass(_ radius:CGFloat = 14) -> some View {
        let shape = RoundedRectangle(cornerRadius:radius,style:.continuous)
        if #available(iOS 26.0,*) {
            self.glassEffect(.regular.interactive(),in:shape)
        } else {
            self.background(.ultraThinMaterial,in:shape)
        }
    }
    @ViewBuilder func timerDock<Content:View>(_ visible:Bool,@ViewBuilder content:()->Content) -> some View {
        if #available(iOS 26.1,*) {
            self.tabViewBottomAccessory(isEnabled:visible) { content() }
        } else {
            self.safeAreaInset(edge:.bottom) {
                if visible { content().resetGlass().padding(.horizontal) }
            }
        }
    }
}
