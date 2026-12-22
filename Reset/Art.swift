import SwiftUI

extension Color {
    static let ink = Color(red:0.96,green:0.96,blue:0.98)
    static let night = Color(red:13/255,green:14/255,blue:19/255)
    static let leaf = Color(red:0.33,green:1,blue:0.70)
    static let mintWash = Color(red:0.07,green:0.16,blue:0.11)
    static let blueInk = Color(red:0.30,green:0.84,blue:1)
    static let violet = Color(red:0.805,green:0.69,blue:1)
    static let ash = Color(red:0.75,green:0.77,blue:0.82)
    static let panel = Color(red:0.105,green:0.106,blue:0.15)
    static let line = Color(red:0.19,green:0.20,blue:0.24)
}
let hues: [Color] = [Color(rgb:0xffa9cf),.blueInk,.violet]
let lights: [Color] = hues
struct Mark: View {
    var size = 30.0
    var body: some View {
        HStack(spacing:7) {
            ZStack {
                Circle().fill(Color.white).frame(width:size*0.89,height:size*0.89)
                Path { path in
                    path.move(to:.init(x:0,y:size*0.6))
                    path.addCurve(to:.init(x:size,y:size*0.53),control1:.init(x:size*0.43,y:size),control2:.init(x:size*0.55,y:size*0.32))
                }.stroke(Color.night,lineWidth:size*0.115)
            }.frame(width:size,height:size)
            Text("Reset").font(.display(size * 0.91)).tracking(-size*0.04)
        }.foregroundStyle(Color.ink)
    }
}
struct Badge: View {
    let icon:String
    var color:Color = .blueInk
    var side:Double = 31
    var body: some View {
        Image(systemName:icon).font(.system(size:side*0.43,weight:.semibold)).foregroundStyle(color)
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
    func tile(selected:Bool = false, tint: Color = .blueInk) -> some View {
        self.padding(.horizontal,16).frame(maxWidth:.infinity,minHeight:44)
            .background(selected ? tint.opacity(0.14) : Color.panel,in:RoundedRectangle(cornerRadius:14))

    }
}
struct Action: View {
    var title: String
    var icon: String = "arrow.right"
    var enabled = true
    var inverted = false
    let tap: () -> Void
    var body: some View {
        Button(action:tap) {
            HStack(spacing:10) {
                Text(title).font(.label(16,.bold))
                if !icon.isEmpty { Image(systemName:icon).font(.system(size:14,weight:.semibold)) }
            }.frame(maxWidth:.infinity).frame(height:46).foregroundStyle(Color.night)
                .background(inverted ? Color.ink:.white,in:Capsule())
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

struct MountainHeader: View {
    let scene: Landscape
    let caption: String
    let title: String
    var action: String? = nil
    var framing:LandscapeFrame = .standard
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        ZStack(alignment:.top) {
            LandscapeArt(scene:scene,framing:framing)
                .padding(.bottom,framing == .compact ? -14:0)
                .id(scene).transition(.opacity)
                .animation(still ? nil:.smooth(duration:0.45),value:scene)
            VStack(spacing:0) {
                Color.clear.aspectRatio(1 / framing.textStart,contentMode:.fit)
                VStack(spacing:6) {
                    Text(caption.uppercased()).small(12).tracking(1.4)
                        .foregroundStyle(scene.accent).fixedSize(horizontal:false,vertical:true)
                        .padding(.horizontal,10).padding(.vertical,3).background(Color.night,in:Capsule())
                    HStack(spacing:12) {
                        Text(title).font(.display(framing == .compact ? 25:framing == .featured ? 30:28)).tracking(-0.7)
                            .fixedSize(horizontal:false,vertical:true)
                        if let action {
                            Image(systemName:action).font(.system(size:16,weight:.semibold))
                                .foregroundStyle(.black).frame(width:44,height:44)
                                .background(.white,in:Circle()).accessibilityHidden(true)
                        }
                    }
                }.multilineTextAlignment(.center).padding(.horizontal,18).foregroundStyle(.white)
            }.padding(.bottom,6)
        }.frame(maxWidth:.infinity).background(Color.night).contentShape(Rectangle())
            .accessibilityElement(children:.combine)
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
                        .foregroundStyle(selected ? Color.night:Color.ash)
                        .padding(.horizontal,5).padding(.vertical,7)
                        .frame(maxWidth:.infinity,minHeight:44)
                        .background {
                            if selected {
                                Capsule().fill(scene.accent)
                                    .padding(4).matchedGeometryEffect(id:"current",in:slide)
                            }
                        }
                }.buttonStyle(Press())
                    .accessibilityLabel(options[i]).accessibilityAddTraits(selected ? .isSelected:[])
            }
        }
        .resetGlass(30)
        .animation(still ? nil:.snappy(duration:0.28),value:selection)
        .accessibilityElement(children:.contain).accessibilityLabel(label)
        .sensoryFeedback(.selection,trigger:selection)
    }
}

extension View {
    @ViewBuilder func resetGlass(_ radius:CGFloat = 24) -> some View {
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
