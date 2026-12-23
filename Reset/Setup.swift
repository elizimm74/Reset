import SwiftUI

struct Setup: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @Environment(\.accessibilityReduceMotion) var still
    var editing = false
    @FocusState var typing: Bool
    @State var preview = false
    @State var end:Date?
    @State var direction = 1.0
    var p:Profile {store.data.draft}
    var draft:Binding<Profile> {$store.data.draft}
    /// One question per page.
    enum Page:Int, CaseIterable {
        case welcome, meet, problem, minute, win
        case goal, scrolling, feeling, score, trade, week
        case barrier, rule, wake, move, place
        case project, action, skill, level, milestone, practice
        case chores, budget, schedule, prompt, name, alerts, projection, ready
    }
    var page:Page {Page(rawValue:store.data.page) ?? .welcome}
    var landscape:Landscape {
        switch page {
        case .welcome,.meet,.ready: .dusk
        case .problem,.wake,.move,.place: .dawn
        case .minute: [.coast,.lake,.dawn,.glacier,.forest,.coast,.summit,.bloom][p.starter ?? 0]
        case .win,.chores: .forest
        case .goal,.trade,.name: .bloom
        case .scrolling,.feeling,.prompt: .coast
        case .score,.projection: .summit
        case .barrier,.rule,.budget,.schedule: .dusk
        case .project,.action,.alerts: .coast
        case .week,.skill,.level,.milestone,.practice: .lake
        }
    }
    /// Pages where Tor stands in the scene.
    var showsTor:Bool {[.meet,.win,.score,.ready].contains(page)}
    var chapter:String {
        switch page {
        case .welcome,.meet: "Hello"
        case .problem,.minute,.win: "Your first win"
        case .goal,.scrolling,.feeling,.score,.trade,.week: "Your time"
        case .barrier,.rule: "Your obstacle"
        case .wake,.move,.place: "Movement"
        case .project,.action: "Deep work"
        case .skill,.level,.milestone,.practice: "Skill practice"
        case .chores: "Chores"
        case .budget,.schedule: "Your schedule"
        case .prompt,.name: "Journal"
        case .alerts: "Reminders"
        case .projection: "In six months"
        case .ready: "Your reset"
        }
    }
    var ready:Bool {
        switch page {
        case .problem: p.starter != nil
        case .feeling: p.feeling != nil
        case .project: !p.focus.clean.isEmpty
        case .skill: !p.skill.clean.isEmpty
        case .level: p.level != nil
        case .schedule,.ready: p.valid
        default: true
        }
    }
    var button:String {
        switch page {
        case .meet: "Say hi"
        case .problem: "Show my reset"
        case .minute: "I did it"
        case .win: "Personalize my routine"
        case .score: "Let’s raise it"
        case .trade: "See what fits"
        case .week: "Plan my day"
        case .place where (p.place ?? "").isEmpty,
             .action where (p.nextAction ?? "").clean.isEmpty,
             .milestone where (p.milestone ?? "").clean.isEmpty,
             .chores where p.dailyChores.isEmpty,
             .name where p.name.clean.isEmpty: "Skip for now"
        case .practice: "Looks good"
        case .budget: "Set my schedule"
        case .alerts: "Remind me"
        case .projection: "See my routine"
        case .ready: editing ? "Save my plan":"Start my reset"
        default: "Continue"
        }
    }
    var starter:Starter {starters[p.starter ?? 0]}
    func quickStart(){
        var fast = p
        fast.minutes = 15
        fast.wakeAlarm = false
        fast.times = [420,540,fast.barrier == .plans ? 990:1140]
        fast.checkIn = "What went well?"
        fast.goal = .routine
        if fast.focus.clean.isEmpty {fast.focus = "Finish one open task"}
        if fast.skill.clean.isEmpty {fast.skill = "Practice a skill"}
        store.data.draft = fast
        finish()
    }
    func go(_ to:Page) {
        typing = false
        direction = to.rawValue < page.rawValue ? -1:1
        UIImpactFeedbackGenerator(style:.light).impactOccurred()
        withAnimation(still ? nil:.smooth(duration:0.29)) { store.data.page = to.rawValue }
    }
    func next() {
        if let after = Page(rawValue:page.rawValue+1) {go(after)} else {finish()}
    }
    func finish() {
        typing = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let alerts = p.wantsAlerts == true
        withAnimation(still ? nil:.easeOut(duration:0.3)) { store.commit(p) }
        if store.data.reminders != alerts { store.remind(alerts) }
        if editing {dismiss()}
    }
    var body: some View {
        VStack(spacing:0) {
            if page == .welcome { welcome }
            else {
                header.background(landscape.sky.ignoresSafeArea(edges:.top))
                ScrollView(showsIndicators:false) {
                    VStack(spacing:16) {
                        content.environment(\.landscapeScene,landscape)
                    }.frame(maxWidth:560).frame(maxWidth:.infinity).padding(.horizontal,19).padding(.bottom,22)
                        .contentShape(Rectangle()).onTapGesture {typing = false}
                }.scrollBounceBehavior(.basedOnSize).scrollDismissesKeyboard(.interactively)
                .id(page).transition(.asymmetric(insertion:.opacity.combined(with:.offset(y:direction*12)),removal:.opacity))
                VStack(spacing:4) {
                    Action(title:button,enabled:ready) {
                        if page == .alerts { draft.wantsAlerts.wrappedValue = true }
                        if page == .minute {store.logStarter()}
                        if page == .trade {draft.minutes.wrappedValue = p.redirect ?? 30}
                        next()
                    }
                    if page == .alerts {
                        Button("Not now") {draft.wantsAlerts.wrappedValue = false; next()}.frame(minHeight:44)
                    } else if page == .minute {
                        Button("Skip this reset"){next()}.frame(minHeight:44)
                    } else if page == .win && !editing {
                        Button("Use the 15-minute plan"){quickStart()}.frame(minHeight:44)
                    }
                }.frame(maxWidth:560).frame(maxWidth:.infinity).padding(.horizontal,19).padding(.top,10).padding(.bottom,12)
            }
        }.multilineTextAlignment(.center).background(Color.paper.ignoresSafeArea()).foregroundStyle(Color.ink)
        .tint(.violet).buttonStyle(Press())
        .sheet(isPresented:$preview) {
            ScrollView {
                VStack(spacing:20) {
                    MountainHeader(scene:.lake,caption:"Preview",title:"A day with Reset",framing:.compact).padding(.horizontal,-24)
                    Text("Here’s a sample. Your answers set the times, activities and length of each block.").foregroundStyle(Color.ash)
                    PlanList(p:Profile())
                    Action(title:"Make my own") { preview = false; go(.meet) }
                }.padding(.horizontal,24).padding(.bottom,20).multilineTextAlignment(.center)
            }.presentationDetents([.large]).presentationDragIndicator(.visible).presentationBackground(Color.paper)
        }
    }
    /// Back, one bar, and a matching space on the right so the bar stays centered.
    var header:some View {
        HStack(spacing:8) {
            Button {go(Page(rawValue:page.rawValue-1) ?? .welcome)} label: {
                Image(systemName:"arrow.left").icon(15,.semibold).frame(width:44,height:44).resetGlass(16)
            }.accessibilityLabel("Back")
            GeometryReader { g in
                ZStack(alignment:.leading) {
                    RoundedRectangle(cornerRadius:3).fill(Color.line)
                    RoundedRectangle(cornerRadius:3).fill(landscape.accent)
                        .frame(width:g.size.width*CGFloat(page.rawValue)/CGFloat(Page.allCases.count-1))
                }
            }.frame(height:8).accessibilityElement().accessibilityLabel("Setup progress")
                .accessibilityValue("Page \(page.rawValue) of \(Page.allCases.count-1)")
            if editing {
                Button {dismiss()} label:{Image(systemName:"xmark").icon(15,.semibold).frame(width:44,height:44).resetGlass(16)}.accessibilityLabel("Cancel")
            } else {
                Color.clear.frame(width:44,height:44)
            }
        }.padding(.horizontal,8)
    }
    var welcome:some View {
        GeometryReader {g in
            let small = g.size.height < 710
            ScrollView(showsIndicators:false) {
                VStack(spacing:0) {
                    WelcomePoster(compact:small)
                    Color.clear.frame(height:24)
                    Text("Make room for the things\nyou keep putting off.")
                        .font(.label(small ? 16:18)).lineSpacing(2).foregroundStyle(Color.ash)
                    // Pushes the buttons to the bottom, like every other page.
                    Spacer(minLength:24)
                    VStack(spacing:4) {
                        Action(title:"Start a one-minute reset"){go(.meet)}
                        Button("Preview a day"){preview = true}.font(.label(15,.semibold)).foregroundStyle(Color.ash).frame(minHeight:44)
                    }.padding(.horizontal,19).padding(.bottom,12)
                }.frame(maxWidth:.infinity,minHeight:g.size.height,alignment:.top)
            }.scrollBounceBehavior(.basedOnSize).landscapeTop(.dusk)
            .overlay(alignment:.topTrailing) {
                if editing {
                    Button {dismiss()} label:{Image(systemName:"xmark").icon(15,.semibold).frame(width:44,height:44).resetGlass(16)}.padding(.trailing,20).padding(.top,8).accessibilityLabel("Return to my plan")
                }
            }
        }
    }
    /// Tor starts sleepy, lifts with the first win, then shows the person’s own number.
    var torLevel:Int {
        switch page {
        case .meet: 20
        case .win: 45
        case .ready: 100
        default: p.startingCharge
        }
    }
    func heading(_ title:String,_ note:String = "") -> some View {
        VStack(spacing:8) {
            MountainHeader(scene:landscape,caption:chapter,title:title,framing:showsTor ? .standard:.compact,
                           tor:showsTor ? Double(torLevel):nil)
                .padding(.horizontal,-19)
            if !note.isEmpty {
                Text(note).font(.label(16)).foregroundStyle(Color.ash)
                    .lineSpacing(2).fixedSize(horizontal:false,vertical:true).padding(.horizontal,6)
            }
        }
    }
    func choice(_ title:String,_ icon:String,_ selected:Bool,_ subtitle:String = "",_ tap:@escaping ()->Void) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(still ? nil:.snappy(duration:0.16)) { tap() }
        } label: {
            HStack(spacing:9) {
                Image(systemName:icon).icon(16,.medium).frame(width:21).foregroundStyle(selected ? Color.paper:.ash)
                VStack(spacing:3) {
                    Text(title).font(.label(14,.bold))
                    if !subtitle.isEmpty {Text(subtitle).font(.label(14)).foregroundStyle(selected ? Color.paper:Color.ash)}
                }.multilineTextAlignment(.center).frame(maxWidth:.infinity).padding(.vertical,8)
                
                Image(systemName:"checkmark.circle.fill").foregroundStyle(Color.paper).font(.body)
                    .frame(width:21).opacity(selected ? 1:0).accessibilityHidden(true)
            }.frame(maxWidth:.infinity,minHeight:45).padding(.horizontal,8)
                .foregroundStyle(selected ? Color.paper:.ink)
                .background(selected ? landscape.accent:.panel,in:RoundedRectangle(cornerRadius:15))

                .contentShape(Rectangle())
        }.accessibilityLabel(title).accessibilityAddTraits(selected ? .isSelected:[])
    }
    func pick(_ options:[String],_ symbols:[String],_ value:Binding<String?>) -> some View {
        let columns = Array(repeating:GridItem(.flexible()),count:options.count > 5 ? 2:1)
        return LazyVGrid(columns:columns,spacing:9) {
            ForEach(options.indices,id:\.self) { i in
                choice(options[i],symbols[i],value.wrappedValue == options[i]) {value.wrappedValue = options[i]}
            }
        }
    }
    func field(_ hint:String,_ value:Binding<String>,_ examples:[String] = [],limit:Int = 44) -> some View {
        VStack(spacing:9) {
            TextField(hint,text:value).font(.label(15,.medium)).focused($typing).submitLabel(.done)
                .onChange(of:value.wrappedValue) { _,s in if s.count>limit {value.wrappedValue = String(s.prefix(limit))} }
                .padding(.horizontal,18).frame(height:46).background(Color.panel,in:RoundedRectangle(cornerRadius:17))
                .multilineTextAlignment(.center).onSubmit { if ready { next() } }
            if !examples.isEmpty {
                FlowChips(examples:examples,value:value).onChange(of:value.wrappedValue){ if examples.contains(value.wrappedValue){ typing = false } }
            }
        }
    }
    func optional(_ b:Binding<String?>) -> Binding<String> {Binding(get:{b.wrappedValue ?? ""},set:{b.wrappedValue = $0})}
    @ViewBuilder var content:some View {
        switch page {
        case .welcome,.meet,.problem,.minute,.win: hello
        case .goal,.scrolling,.feeling,.score,.trade,.week: time
        case .barrier,.rule,.wake,.move,.place,.project,.action: day
        case .skill,.level,.milestone,.practice,.chores: habits
        case .budget,.schedule,.prompt,.name,.alerts,.projection,.ready: wrapUp
        }
    }
}

struct FlowChips: View {
    @Environment(\.landscapeScene) private var scene
    let examples:[String]
    @Binding var value:String
    var body:some View {
        LazyVGrid(columns:[GridItem(.adaptive(minimum:146),spacing:10)],spacing:10) {
            ForEach(examples,id:\.self) { item in
                let on = value == item
                Button { withAnimation(.bouncy){value = item}; UISelectionFeedbackGenerator().selectionChanged() } label: {
                    Text(item).font(.label(14,.semibold)).padding(.horizontal,8).frame(maxWidth:.infinity,minHeight:44)
                        .foregroundStyle(on ? Color.paper:.ink)
                        .background(on ? scene.accent:Color.panel,in:RoundedRectangle(cornerRadius:12))
                }.accessibilityAddTraits(on ? .isSelected:[])
            }
        }
    }
}

#Preview("Onboarding") {
    Setup().environmentObject(Store(defaults:UserDefaults(suiteName:"reset.previews.setup")!)).font(.label(16,.medium)).preferredColorScheme(.light)
}
