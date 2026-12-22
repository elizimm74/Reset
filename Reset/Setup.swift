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
    var step:Int {store.data.page}
    var landscape:Landscape {
        switch step {
        case 1: .dawn
        case 2: [.coast,.lake,.dawn,.glacier,.forest,.coast,.summit,.bloom][p.starter ?? 0]
        case 3: .forest
        case 4,16,21: .summit
        case 5,13,19: .coast
        case 6,14,20: .bloom
        case 7,11,17: .lake
        case 8,12: .glacier
        case 9,15: .forest
        case 10,18: .dawn
        default: .dusk
        }
    }
    var compactScene:Bool {
        [1,4,8,10,11,12,13,14,15,19,20].contains(step)
    }
    var chapter:String {
        switch step {
        case 1...3: "Your first win"
        case 4...7: "Find your time"
        case 8...9: "Your obstacle"
        case 10...11: "Movement"
        case 12...13: "Deep work"
        case 14...16: "Skill practice"
        case 17...18: "Your schedule"
        case 19: "Journal"
        case 20: "Reminders"
        case 21: "In six months"
        default: "Your reset"
        }
    }
    var ready:Bool {
        switch step {
        case 1: p.starter != nil
        case 12: !p.focus.clean.isEmpty
        case 14: !p.skill.clean.isEmpty
        case 15: p.level != nil
        case 18,22: p.valid
        default: true
        }
    }
    var button:String {
        switch step {
        case 1: "Show my reset"
        case 2: "I did it"
        case 3: "Personalize my routine"
        case 6: "See what fits"
        case 7: "Plan my day"
        case 13 where (p.nextAction ?? "").clean.isEmpty: "Skip for now"
        case 15: "Build my first week"
        case 17: "Set my schedule"
        case 20: "Remind me"
        case 21: "See my routine"
        case 22: editing ? "Save my plan":"Start my reset"
        default: "Continue"
        }
    }
    var starter:Starter {starters[p.starter ?? 0]}
    var starterPlan:Profile {
        var fast = p
        fast.minutes = 15
        fast.wakeAlarm = false
        fast.times = [420,540,fast.barrier == .plans ? 990:1140]
        fast.checkIn = "What went well?"
        fast.goal = .routine
        if fast.focus.clean.isEmpty {fast.focus = "Finish one open task"}
        if fast.skill.clean.isEmpty {fast.skill = "Practice a skill"}
        return fast
    }
    func quickStart() {
        store.data.draft = starterPlan
        go(23)
    }
    func go(_ to:Int) {
        typing = false
        direction = to < step ? -1:1
        if to == 23 {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            let alerts = p.wantsAlerts == true
            withAnimation(still ? nil:.easeOut(duration:0.3)) { store.commit(p) }
            if store.data.reminders != alerts { store.remind(alerts) }
            if editing {dismiss()}
        } else {
            UIImpactFeedbackGenerator(style:.light).impactOccurred()
            withAnimation(still ? nil:.smooth(duration:0.29)) { store.data.page = to }
        }
    }
    var body: some View {
        VStack(spacing:0) {
            if step == 0 { welcome }
            else {
                header.background(landscape.sky.saturation(0.46).ignoresSafeArea(edges:.top))
                ScrollView(showsIndicators:false) {
                    VStack(spacing:13) {
                        content.environment(\.landscapeScene,landscape)
                    }.frame(maxWidth:.infinity).padding(.horizontal,19).padding(.bottom,22)
                        .contentShape(Rectangle()).onTapGesture {typing = false}
                }.scrollBounceBehavior(.basedOnSize,axes:.vertical).scrollDismissesKeyboard(.interactively)
                .id(step).transition(.asymmetric(insertion:.opacity.combined(with:.offset(y:direction*12)),removal:.opacity))
                VStack(spacing:4) {
                    Action(title:button,enabled:ready) {
                        if step == 20 { draft.wantsAlerts.wrappedValue = true }
                        if step == 2 {store.logStarter()}
                        if step == 6 {draft.minutes.wrappedValue = p.redirect ?? 30}
                        go(step+1)
                    }
                    if step == 20 {
                        Button("Not now") {draft.wantsAlerts.wrappedValue = false; go(21)}.frame(height:41)
                    } else if step == 2 {
                        Button("Skip this reset"){go(3)}.frame(height:41)
                    } else if step == 3 && !editing {
                        Button("Use the 15-minute plan"){quickStart()}.frame(height:41)
                    }
                }.padding(.horizontal,19).padding(.top,10).padding(.bottom,12)
            }
        }.multilineTextAlignment(.center).background(Color.night.ignoresSafeArea()).foregroundStyle(Color.ink)
        .tint(.white).buttonStyle(Press())
        .sheet(isPresented:$preview) {
            ScrollView {
                VStack(spacing:20) {
                    MountainHeader(scene:.lake,caption:"Preview",title:"A day with Reset").padding(.horizontal,-24)
                    Text("Here’s a sample. Your answers set the times, activities and length of each block.").foregroundStyle(Color.ash)
                    PlanList(p:Profile())
                    Action(title:"Make my own") { preview = false; go(1) }
                }.padding(.horizontal,24).padding(.bottom,20).multilineTextAlignment(.center)
            }.presentationDetents([.large]).presentationDragIndicator(.visible).presentationBackground(Color.night)
        }
    }
    var header:some View {
        HStack(spacing:0) {
            Button {go(step-1)} label: {
                Image(systemName:"arrow.left").font(.system(size:16,weight:.semibold)).frame(width:44,height:44)
            }.accessibilityLabel("Back")
            Spacer()
            Text("\(step) / 22").small(13).foregroundStyle(Color.ink).monospacedDigit()
                .accessibilityLabel("Step \(step) of 22")
            if editing {
                Button {dismiss()} label:{Image(systemName:"xmark").frame(width:44,height:44)}.accessibilityLabel("Cancel")
            }
        }.padding(.leading,10).padding(.trailing,editing ? 8:20)
        .frame(height:72)
        .overlay {
            DailyBattery(expression:reaction,progress:CGFloat(step)/22,scale:0.53)
                .allowsHitTesting(false)
        }
    }

    private var reaction:BatteryExpression {
        switch step {
        case 2: return end == nil ? .wink : .focused
        case 3:
            return store.tasks(for:store.id).contains { $0.title == starter.task && $0.done } ? .cheering:.smile
        default: return p.expression(at:step)
        }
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
                    Color.clear.frame(height:24)
                    VStack(spacing:6) {
                        Action(title:"Start a one-minute reset"){go(1)}
                        Button("Preview a day"){preview = true}.font(.label(15,.semibold)).foregroundStyle(Color.ash).frame(minHeight:44)
                    }.padding(.horizontal,19).padding(.bottom,7)
                }.frame(maxWidth:.infinity,minHeight:g.size.height,alignment:.top)
            }.resetScrollSurface()
            .overlay(alignment:.topTrailing) {
                if editing {
                    Button {dismiss()} label:{Image(systemName:"xmark").font(.system(size:13,weight:.semibold)).frame(width:40,height:40).background(Color.panel,in:Circle())}.padding(.trailing,20).padding(.top,8).accessibilityLabel("Return to my plan")
                }
            }
        }
    }
    func heading(_ title:String,_ note:String = "") -> some View {
        VStack(spacing:8) {
            MountainHeader(scene:landscape,caption:chapter,title:title,framing:compactScene ? .compact:.standard,artwork:"Setup"+landscape.rawValue)
                .padding(.horizontal,-19)
            if !note.isEmpty {
                Text(note).font(.label(15)).foregroundStyle(Color.ash)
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
                Image(systemName:icon).font(.system(size:16,weight:.medium)).frame(width:21).foregroundStyle(selected ? Color.night:.ash)
                VStack(spacing:3) {
                    Text(title).font(.label(14,.bold))
                    if !subtitle.isEmpty {Text(subtitle).font(.label(14)).foregroundStyle(selected ? Color.night:Color.ash)}
                }.multilineTextAlignment(.center).padding(.vertical,8)
                
                if selected {Image(systemName:"checkmark.circle.fill").foregroundStyle(Color.night).font(.body).transition(.scale.combined(with:.opacity))}
            }.frame(maxWidth:.infinity,minHeight:45).padding(.horizontal,8)
                .foregroundStyle(selected ? Color.night:.ink)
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
                .onSubmit { if ready { go(step+1) } }
            if !examples.isEmpty {
                FlowChips(examples:examples,value:value).onChange(of:value.wrappedValue){ if examples.contains(value.wrappedValue){ typing = false } }
            }
        }
    }
    func optional(_ b:Binding<String?>) -> Binding<String> {Binding(get:{b.wrappedValue ?? ""},set:{b.wrappedValue = $0})}
    @ViewBuilder var content:some View {
        switch step {
        case 1...7: discover
        case 8...16: build
        default: finish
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
                        .foregroundStyle(on ? Color.night:.ink)
                        .background(on ? scene.accent:Color.panel,in:Capsule())
                }.accessibilityAddTraits(on ? .isSelected:[])
            }
        }
    }
}

// Derive the face from the draft so back navigation and resumed setup
// always show the response to the current answer.
extension Profile {
    func expression(at step:Int) -> BatteryExpression {
        switch step {
        case 1:
            guard let starter else {return .curious}
            let faces:[BatteryExpression] = [.surprised,.wink,.sleepy,.focused,.calm,.curious,.starry,.smile]
            return faces.indices.contains(starter) ? faces[starter]:.smile
        case 4,7:
            switch goal {
            case .business,.career: return .starry
            case .work,.study: return .focused
            case .creative: return .love
            case .skill: return .curious
            case .body,.energy: return .cheering
            case .routine: return .calm
            }
        case 5:
            guard let screenMinutes else {return .curious}
            return screenMinutes < 60 ? .calm : screenMinutes < 180 ? .smile : screenMinutes < 360 ? .surprised:.sleepy
        case 6,17:
            switch step == 6 ? redirect ?? 30 : minutes {
            case ..<30: return .wink
            case 30..<45: return .smile
            case 45..<60: return .focused
            case 60..<90: return .cheering
            default: return .starry
            }
        case 8:
            switch barrier {
            case .snooze,.tired: return .sleepy
            case .overwhelm: return .calm
            case .interruptions: return .surprised
            case .perfection: return .curious
            case .phone: return .focused
            case .bored: return .wink
            case .plans: return .smile
            }
        case 9: return (rule ?? "").clean.isEmpty ? .focused:.wink
        case 10:
            if customSoundID != nil {return .love}
            switch tone {
            case .drift,.ripple: return .calm
            case .pulse: return .focused
            case .bloom: return .love
            case .glass: return .surprised
            case .orbit: return .starry
            case nil: return times[0] < 360 ? .sleepy : .smile
            }
        case 11:
            switch move {
            case .yoga,.stretch: return .calm
            case .dance: return .love
            case .lift,.sport: return .focused
            case .run,.cycle: return .cheering
            case .swim: return .starry
            case .walk,.own: return .wink
            }
        case 12: return focus.clean.isEmpty ? .curious:.focused
        case 13: return (nextAction ?? "").clean.isEmpty ? .curious:.cheering
        case 14:
            guard !skill.clean.isEmpty else {return .curious}
            switch skills.first(where:{$0.name == skill})?.group {
            case "Tech": return .focused
            case "Music": return .love
            case "Creative": return .starry
            case "Life": return .calm
            default: return .wink
            }
        case 15:
            if !(milestone ?? "").clean.isEmpty {return .starry}
            switch level {
            case "Just starting": return .wink
            case "Some experience": return .focused
            case "Already practicing": return .cheering
            default: return .curious
            }
        case 16: return .starry
        case 18: return valid ? .smile:.curious
        case 19:
            switch checkIn {
            case "What am I grateful for?": return .love
            case "What gave me energy?","What went well?": return .cheering
            case "What felt difficult?","What can I simplify?": return .calm
            case "What will I do tomorrow?": return .focused
            default: return .curious
            }
        case 20: return .wink
        case 21: return .starry
        case 22: return .cheering
        default: return .smile
        }
    }
}
