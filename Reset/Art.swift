import SwiftUI

extension Color {
    /// The whole app, onboarding included, uses the second (night) color of each pair.
    /// The app is locked to dark in Reset.swift and the project settings.
    static func pair(_ light:Int,_ dark:Int) -> Color {
        Color(uiColor:UIColor { traits in UIColor(Color(rgb:traits.userInterfaceStyle == .dark ? dark:light)) })
    }
    static let ink = pair(0x1f2547,0xf5f5fa)
    static let paper = pair(0xffffff,0x0d0e13)
    static let panel = pair(0xf2f3fb,0x1b1c26)
    static let line = pair(0xe0e3f0,0x30333d)
    static let ash = pair(0x5a6283,0xbfc4d1)
    // One main color and two that support it.
    static let violet = pair(0x6546c9,0xcdb0ff)
    static let coral = pair(0xc2432b,0xffacce)
    static let leaf = pair(0x13795b,0x54ffb3)
    static let mintWash = pair(0xe4f5ee,0x12291c)
}
let hues: [Color] = [.coral,.violet,.leaf]
let lights: [Color] = hues
struct Mark: View {
    var size = 30.0
    var body: some View {
        HStack(spacing:7) {
            Path { path in
                path.addRoundedRect(in:CGRect(x:size*0.84,y:size*0.4,width:size*0.13,height:size*0.24),cornerSize:CGSize(width:size*0.05,height:size*0.05))
                path.addRoundedRect(in:CGRect(x:0,y:size*0.23,width:size*0.88,height:size*0.58),cornerSize:CGSize(width:size*0.17,height:size*0.17))
            }.fill(Color.violet).overlay {
                Image(systemName:"bolt.fill").resizable().aspectRatio(contentMode:.fit).frame(height:size*0.38).offset(x:-size*0.06,y:size*0.02).foregroundStyle(Color.paper)
            }.frame(width:size,height:size).accessibilityHidden(true)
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
    /// A row of content. Content stays flat so the glass controls stand out above it.
    func tile(selected:Bool = false, tint: Color = .violet) -> some View {
        self.padding(.horizontal,16).frame(maxWidth:.infinity,minHeight:48)
            .background(selected ? tint.opacity(0.14):.panel,in:RoundedRectangle(cornerRadius:24,style:.continuous))
    }
    /// A full-width button with the same shape as a tile.
    func glassTile() -> some View {
        self.padding(.horizontal,16).frame(maxWidth:.infinity,minHeight:48).soft(.panel)
    }
    /// A rounded, borderless button. Glass on the night pages; the light color is the fallback for a light appearance.
    func soft(_ light:Color,tint:Color? = nil,radius:CGFloat = 24) -> some View {
        modifier(Soft(light:light,tint:tint,radius:radius))
    }
}
private struct Soft:ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let light:Color
    let tint:Color?
    let radius:CGFloat
    func body(content:Content) -> some View {
        if scheme == .dark { content.resetGlass(radius,tint:tint) }
        else if tint != nil { content.resetGlass(radius,tint:light,strength:1) }
        else { content.background(light,in:RoundedRectangle(cornerRadius:radius,style:.continuous)) }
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
            }.padding(.vertical,8).frame(maxWidth:.infinity,minHeight:52).foregroundStyle(Color.white)
                .resetGlass(26,tint:Color(rgb:0x6546c9),strength:1)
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

/// A scene, then one short centered title below it.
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
                // The middle of every scene already matches the page here.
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
                        .foregroundStyle(selected ? Color.ink:Color.ash)
                        .padding(.horizontal,5).padding(.vertical,7)
                        .frame(maxWidth:.infinity,minHeight:44)
                        .background {
                            if selected {
                                Color.clear.resetGlass(20,tint:scene.accent).padding(4)
                                    .matchedGeometryEffect(id:"current",in:slide)
                            }
                        }
                }.buttonStyle(Press())
                    .accessibilityLabel(options[i]).accessibilityAddTraits(selected ? .isSelected:[])
            }
        }
        .background(Color.panel,in:RoundedRectangle(cornerRadius:24,style:.continuous))
        .animation(still ? nil:.bouncy(duration:0.38),value:selection)
        .accessibilityElement(children:.contain).accessibilityLabel(label)
        .sensoryFeedback(.selection,trigger:selection)
    }
}

/// Neighboring glass buttons. They share one layer, and pieces named with `morph` flow out of
/// and back into each other when they come and go. Keep `spacing` equal to the gap between them.
struct GlassGroup<Content:View>:View {
    var spacing:CGFloat = 8
    @ViewBuilder let content:Content
    var body:some View {
        if #available(iOS 26.0,*) {
            GlassEffectContainer(spacing:spacing) {content}
        } else { content }
    }
}

extension View {
    @ViewBuilder func morph(_ id:String,in space:Namespace.ID) -> some View {
        if #available(iOS 26.0,*) { self.glassEffectID(id,in:space) } else { self }
    }
    /// The button a sheet grows out of, and the sheet itself.
    @ViewBuilder func morphSource(_ id:String,in space:Namespace.ID) -> some View {
        if #available(iOS 18.0,*) { self.matchedTransitionSource(id:id,in:space) } else { self }
    }
    @ViewBuilder func morphSheet(_ id:String,in space:Namespace.ID) -> some View {
        if #available(iOS 18.0,*) { self.navigationTransition(.zoom(sourceID:id,in:space)) } else { self }
    }
    /// From iOS 26 the system draws sheets and bars in glass, so the app’s own backgrounds step aside.
    @ViewBuilder func sheetSurface() -> some View {
        if #available(iOS 26.0,*) { self } else { self.presentationBackground(Color.paper) }
    }
    @ViewBuilder func sceneBar(_ scene:Landscape) -> some View {
        if #available(iOS 26.0,*) { self }
        else { self.toolbarBackground(scene.sky,for:.navigationBar).toolbarBackground(.visible,for:.navigationBar) }
    }
    @ViewBuilder func bottomBar<Bar:View>(@ViewBuilder _ bar:()->Bar) -> some View {
        if #available(iOS 26.0,*) { self.safeAreaBar(edge:.bottom) {bar()} }
        else { self.safeAreaInset(edge:.bottom) {bar().background(Color.paper)} }
    }
    /// The tab bar folds into a small piece of glass while you read down a page.
    @ViewBuilder func foldingTabs() -> some View {
        if #available(iOS 26.0,*) { self.tabBarMinimizeBehavior(.onScrollDown) } else { self }
    }
    @ViewBuilder func resetGlass(_ radius:CGFloat = 24,tint:Color? = nil,strength:Double = 0.36) -> some View {
        let shape = RoundedRectangle(cornerRadius:radius,style:.continuous)
        let wash = tint?.opacity(strength)
        if #available(iOS 26.0,*) {
            self.glassEffect(.regular.tint(wash).interactive(),in:shape)
        } else {
            self.background(wash ?? Color.white.opacity(0.07),in:shape).background(.ultraThinMaterial,in:shape)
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
