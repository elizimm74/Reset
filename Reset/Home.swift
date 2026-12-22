import SwiftUI

func duration(_ value: Double) -> String {
    let n = Int(ceil(value))
    return String(format:"%02d:%02d",n/60,n%60)
}
struct SessionView: View {
    @Binding var selection: Int
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var still
    var i:Int { selection }
    var scene:Landscape { .forSession(i) }
    @State var replace = false
    @State var minutes = 0
    var p: Profile {store.profile}
    var active: Session? { store.data.session?.slot == i ? store.data.session:nil }
    var body: some View {
        TimelineView(.periodic(from:.now,by:1)) { c in
            let total = active?.total ?? Double((minutes == 0 ? p.lengths[i]:minutes)*60)
            let left = active?.left(c.date) ?? total
            let elapsed = total > 0 ? min(1,max(0,1-left/total)):1
            ScrollView(showsIndicators:false) {
                VStack(spacing:12) {
                    SessionDial(slot:i,title:p.titles[i],left:left,elapsed:elapsed,share:p.shares[i],completed:store.done.contains(i))
                        .padding(.horizontal,-18)
                    if active == nil { SceneSelector(label:"Activity",options:["Move","Work","Practice"],scene:scene,selection:$selection) }
                    if active == nil && !store.done.contains(i) {
                        HStack(spacing:7) {
                            ForEach(Array(Set([5,15,25,p.lengths[i]])).sorted(),id:\.self){n in
                                Button {withAnimation(.bouncy){minutes = n}} label:{
                                    Text(n == p.lengths[i] ? "Plan · \(n)m":"\(n)m").font(.label(12,.semibold))
                                        .frame(maxWidth:.infinity,minHeight:44).foregroundStyle(minutes == n ? Color.night:.ink)
                                        .background(minutes == n ? scene.accent:.panel,in:Capsule())
                                }.buttonStyle(Press()).accessibilityLabel("Timer \(n) minutes")
                                    .accessibilityAddTraits(minutes == n ? .isSelected:[])
                            }
                        }
                    }
                    if !store.done.contains(i) {
                        let ended = left == 0
                        let paused = active?.started == nil
                        Action(title:ended ? "Start again":active == nil ? "Start timer":paused ? "Resume":"Pause",icon:paused || ended ? "play.fill":"pause.fill") {
                            if store.data.session != nil && active == nil { replace = true }
                            else { store.timer(i,minutes:minutes == 0 ? nil:minutes) }
                        }
                    }
                    HStack(spacing:10) {
                    BlockerButton()
                    Button {store.toggle(i)} label: {
                        Text(store.done.contains(i) ? "Undo completion":"Mark complete")
                            .font(.label(14,.semibold)).lineLimit(1).minimumScaleFactor(0.75)
                            .frame(maxWidth:.infinity,minHeight:46).contentShape(Rectangle())
                    }.foregroundStyle(Color.leaf).resetGlass()
                    }
                    if i == 0 { MovementGuide(move:p.move,total:total,left:left) }
                    if minutes != p.lengths[i] && !store.done.contains(i) {
                        Text("Completing this counts as \(p.lengths[i]) planned minutes.").font(.label(12)).foregroundStyle(Color.ash)
                    }
                    if i != 0 {Text(p.tip(i,day:store.day-1)).foregroundStyle(Color.ash).multilineTextAlignment(.center)}
                    if i == p.barrier.slot {
                        DisclosureGroup("My reminder") {Text(p.cue).font(.label(16,.medium)).multilineTextAlignment(.center).padding(.vertical,14).tile(selected:true,tint:hues[i])}
                    }
                    if active != nil { Button("Reset timer") {store.clearTimer()}.foregroundStyle(Color.ash) }
                }.padding(.horizontal,18).padding(.bottom,18)
            }.landscapeTop(scene)
        }.foregroundStyle(Color.ink)
        .onChange(of:selection,initial:true) {
            minutes = Int((active?.total ?? Double(p.lengths[i]*60))/60)
        }
        .sensoryFeedback(.success,trigger:store.done.count){$1>$0}
        .confirmationDialog("Stop your other timer and start this one?",isPresented:$replace,titleVisibility:.visible) {
            Button("Switch timer") {store.clearTimer(); store.timer(i,minutes:minutes)}
        }
    }
}

extension Move {
    var drills:[String] {
        switch self {
        case .lift: ["Chair squats • Sit back to a sturdy chair, then stand. Try 6 slow reps and rest.","Wall push-ups • Hands at shoulder height. Bend your elbows, press back for 6 reps, then rest.","Calf raises • Hold a counter. Lift your heels slowly, lower, repeat 8 times and rest."]
        case .walk: ["Walk tall at a comfortable pace, looking ahead.","Pick up your cadence with shorter steps and relaxed arms.","Ease back until conversation feels easy."]
        case .run: ["Start with a brisk walk. Keep shoulders loose.","Jog lightly with short steps, landing under your hips.","Recover at a walk. Slow your breathing before the next interval."]
        case .cycle: ["Pedal in an easy gear with relaxed hands.","Increase cadence slightly while keeping your hips steady.","Shift to an easy gear and let your legs spin freely."]
        case .yoga: ["Mountain pose • Stand tall, soften your knees and take slow breaths.","Side bend • Reach one arm overhead. Alternate sides every two breaths.","Standing cat-cow • Hands on thighs, gently round and release your back."]
        case .dance: ["Step right and tap left. Reverse on the next two beats.","Add a shoulder roll every four beats while stepping.","March for eight counts, then repeat the step-tap."]
        case .sport: ["March in place, gently lifting alternate knees.","Take three small side steps each way. Stay balanced.","Walk back and forth between two markers, changing direction slowly."]
        case .swim: ["In a supervised pool, start with an easy length at your own pace.","Use a comfortable stroke. Keep your neck relaxed and breathe normally.","Rest at the wall after a length. Check the timer only when stationary."]
        case .stretch: ["Roll your shoulders slowly backwards, then forwards.","Seated, extend one knee at a time and circle that ankle.","Stand tall and gently reach sideways, alternating arms."]
        case .own: ["Rehearse your chosen movement slowly without added resistance.","Do one comfortable set, stopping before your form changes.","Rest and reset your posture. Make the next set easier if needed."]
        }
    }
    func routine(seconds:Int) -> [(title:String, cue:String, length:Int)] {
        let warm = min(120,seconds/5)
        let blocks = max(1,(seconds-2*warm)/180)*3
        let work = seconds-2*warm
        let cues = drills
        var steps = [("Warm up", self == .swim ? "Start with gentle shoulder rolls on deck." : "March gently in place and loosen your shoulders.",warm)]
        for n in 0..<blocks {
            steps.append(("Round \(n/3+1)  ·  \(n%3+1) of 3",cues[n%3],work*(n+1)/blocks-work*n/blocks))
        }
        steps.append(("Cool down","Reduce your pace gradually. Relax your shoulders and breathe normally.",warm))
        return steps
    }
}

struct MovementGuide:View {
    let move:Move
    let total:Double
    let left:Double
    @State private var expanded = false
    var body:some View {
        let steps = move.routine(seconds:Int(total))
        let ends = steps.reduce(into:[Int]()) { $0.append(($0.last ?? 0)+$1.length) }
        let index = ends.firstIndex(where:{Double($0)>total-left}) ?? steps.count-1
        let step = steps[index]
        VStack(spacing:9) {
            HStack {
                Text(left <= 0 ? "Finished":step.title)
                Spacer()
                Text(duration(max(0,Double(ends[index])-total+left))).monospacedDigit()
            }.small(15).foregroundStyle(Landscape.dawn.accent)
            HStack(spacing:4) {
                ForEach(steps.indices,id:\.self){ j in
                    Capsule().fill(j <= index ? Landscape.dawn.accent:Color.line).frame(height:4)
                }
            }.accessibilityHidden(true)
            Text(left <= 0 ? "Take a moment to recover.":step.cue).font(.label(16,.semibold)).frame(maxWidth:.infinity)
            DisclosureGroup("Workout steps",isExpanded:$expanded) {
                ForEach(steps.indices,id:\.self) { j in
                    VStack(alignment:.leading,spacing:4) {
                        Text(steps[j].title+"   "+duration(Double(steps[j].length))).small(14)
                        Text(steps[j].cue).font(.label(14))
                    }.frame(maxWidth:.infinity,alignment:.leading).multilineTextAlignment(.leading)
                        .foregroundStyle(j == index ? Landscape.dawn.accent:Color.ash).padding(.vertical,6)
                }
            }.font(.label(14,.bold))
        }.padding(15).background(Color.panel,in:RoundedRectangle(cornerRadius:18))
            .sensoryFeedback(.selection,trigger:index)
    }
}

private struct SessionDial:View {
    let slot:Int
    let title:String
    let left:Double
    let elapsed:Double
    let share:Int
    let completed:Bool
    @Environment(\.accessibilityReduceMotion) var still
    var scene:Landscape {.forSession(slot)}
    var colors:[Int] {
        switch slot {
        case 0: [0xea91b4,0xb86392,0x793e72,0x49284b,0x261b30,0x0d0e13]
        case 1: [0x83cdf1,0x4698ce,0x2c649f,0x253e62,0x18263d,0x0d0e13]
        default: [0x75dec6,0x35a898,0x227579,0x204552,0x172735,0x0d0e13]
        }
    }
    var body:some View {
        ZStack {
            Valley(sky:scene.sky,ridges:colors)
            VStack(spacing:10) {
                ZStack {
                    Circle().fill(Color.night.opacity(0.86))
                    Circle().stroke(scene.accent.opacity(0.25),lineWidth:4)
                    Circle().trim(from:0,to:max(0,1-elapsed))
                        .stroke(scene.accent,style:StrokeStyle(lineWidth:4,lineCap:.round))
                        .rotationEffect(.degrees(-90))
                    Circle().inset(by:11).stroke(scene.accent.opacity(0.6),style:StrokeStyle(lineWidth:6,dash:[1.4,5.6]))
                    VStack(spacing:2) {
                        Image(systemName:completed ? "checkmark":icons[slot]).foregroundStyle(scene.accent)
                        Text(duration(left)).font(.display(40)).tracking(-1.5)
                            .lineLimit(1).minimumScaleFactor(0.65).monospacedDigit()
                            .contentTransition(.numericText(countsDown:true)).animation(still ? nil:.snappy,value:Int(left))
                        Text(completed ? "COMPLETE":left == 0 ? "TIME’S UP":"+\(share)% TODAY").small(11).tracking(0.8).foregroundStyle(scene.accent)
                    }.padding(.horizontal,16)
                }.frame(width:158,height:158)
                Text(title).font(.display(24)).tracking(-0.6).lineLimit(2).padding(.horizontal,20)
            }.padding(.top,12).padding(.bottom,6)
        }.allowsHitTesting(false)
    }
}
