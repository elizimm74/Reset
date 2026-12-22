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
    @Namespace private var glass
    @State var minutes = 0
    var p: Profile {store.profile}
    var active: Session? { store.data.session?.slot == i ? store.data.session:nil }
    var body: some View {
        TimelineView(.periodic(from:.now,by:1)) { c in
            let total = active?.total ?? Double((minutes == 0 ? p.lengths[i]:minutes)*60)
            let left = active?.left(c.date) ?? total
            let elapsed = total > 0 ? min(1,max(0,1-left/total)):1
            ScrollView(showsIndicators:false) {
                VStack(spacing:14) {
                    LandscapeArt(scene:scene,tor:Double(store.charge)).padding(.horizontal,-18)
                        .animation(still ? nil:.smooth(duration:0.32),value:scene)
                    VStack(spacing:2) {
                        Text(left == 0 ? "Session finished" : p.titles[i]).font(.label(17,.bold)).foregroundStyle(scene.accent)
                        Text(duration(left)).font(.display(64)).tracking(-2)
                            .contentTransition(.numericText(countsDown:true))
                            .animation(still ? nil:.snappy,value:Int(left)).monospacedDigit()
                    }
                    if active != nil {
                        Meter(value:elapsed,color:scene.accent,height:14).padding(.horizontal,14)
                            .accessibilityElement().accessibilityLabel("Session progress").accessibilityValue("\(Int(elapsed*100)) percent")
                    }
                    if active == nil { SceneSelector(label:"Activity",options:["Move","Work","Practice"],scene:scene,selection:$selection) }
                    controls(left:left)
                    if minutes != p.lengths[i] && !store.done.contains(i) {
                        Text("Counts as your planned \(p.lengths[i]) minutes.").font(.label(14)).foregroundStyle(Color.ash)
                    }
                    BlockerButton()
                    if i == 0 { MovementGuide(move:p.move,total:total,left:left) }
                    else {
                        Text(p.tip(i,day:store.day-1)).font(.label(16)).lineSpacing(3).multilineTextAlignment(.center)
                            .padding(18).frame(maxWidth:.infinity).background(Color.panel,in:RoundedRectangle(cornerRadius:24))
                    }
                    if i == p.barrier.slot {
                        DisclosureGroup("My reminder") {Text(p.cue).font(.label(16,.medium)).multilineTextAlignment(.center).padding(.vertical,14).tile(selected:true,tint:hues[i])}
                    }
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
    /// Starting folds the lengths into the main button, and Reset timer splits off from it.
    private func controls(left:Double) -> some View {
        let done = store.done.contains(i), ended = left == 0, paused = active?.started == nil
        return GlassGroup(spacing:10) {
            VStack(spacing:10) {
                if active == nil && !done {
                    HStack(spacing:10) {
                        ForEach(Array(Set([5,15,25,p.lengths[i]])).sorted(),id:\.self){n in
                            Button {withAnimation(.bouncy){minutes = n}} label:{
                                Text("\(n) min").font(.label(14,.semibold))
                                    .frame(maxWidth:.infinity,minHeight:44).foregroundStyle(minutes == n ? Color.white:.ink)
                                    .soft(minutes == n ? scene.accent:.panel,tint:minutes == n ? scene.accent:nil,radius:22)
                            }.buttonStyle(Press()).morph("length\(n)",in:glass).accessibilityLabel("Timer \(n) minutes")
                                .accessibilityAddTraits(minutes == n ? .isSelected:[])
                        }
                    }
                }
                if !done {
                    HStack(spacing:10) {
                        Action(title:ended ? "Start again":active == nil ? "Start timer":paused ? "Resume":"Pause",icon:paused || ended ? "play.fill":"pause.fill") {
                            if store.data.session != nil && active == nil { replace = true }
                            else { withAnimation(motion) {store.timer(i,minutes:minutes == 0 ? nil:minutes)} }
                        }.morph("main",in:glass)
                        if active != nil {
                            Button {withAnimation(motion) {store.clearTimer()}} label:{
                                Image(systemName:"arrow.counterclockwise").icon(17,.semibold)
                                    .frame(width:76).frame(minHeight:52).resetGlass(26)
                            }.morph("reset",in:glass).accessibilityLabel("Reset timer")
                        }
                    }
                }
                Button {withAnimation(motion) {store.toggle(i)}} label: {
                    Text(done ? "Undo completion":"Mark complete").font(.label(16,.semibold))
                        .foregroundStyle(Color.leaf).frame(maxWidth:.infinity,minHeight:48).soft(.mintWash)
                }.morph("complete",in:glass)
            }
        }
    }
    private var motion:Animation? {still ? nil:.bouncy(duration:0.45)}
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
            HStack(spacing:10) {
                Text(left <= 0 ? "Finished":step.title)
                Text(duration(max(0,Double(ends[index])-total+left))).monospacedDigit()
            }.small(15).foregroundStyle(Landscape.dawn.accent)
            Text(left <= 0 ? "Take a moment to recover.":step.cue).font(.label(16,.semibold)).frame(maxWidth:.infinity)
            DisclosureGroup("Workout steps",isExpanded:$expanded) {
                ForEach(steps.indices,id:\.self) { j in
                    VStack(spacing:4) {
                        Text(steps[j].title+"   "+duration(Double(steps[j].length))).small(14)
                        Text(steps[j].cue).font(.label(14))
                    }.frame(maxWidth:.infinity).multilineTextAlignment(.center)
                        .foregroundStyle(j == index ? Landscape.dawn.accent:Color.ash).padding(.vertical,6)
                }
            }.font(.label(14,.bold))
        }.padding(15).background(Color.panel,in:RoundedRectangle(cornerRadius:24))
            .sensoryFeedback(.selection,trigger:index)
    }
}
