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
                    SessionHeader(slot:i,title:p.titles[i],left:left,elapsed:elapsed,share:p.shares[i],completed:store.done.contains(i))
                        .padding(.horizontal,-18)
                    if active == nil { SceneSelector(label:"Activity",options:["Move","Work","Practice"],scene:scene,selection:$selection) }
                    if active == nil && !store.done.contains(i) {
                        HStack(spacing:7) {
                            ForEach(Array(Set([5,15,25,p.lengths[i]])).sorted(),id:\.self){n in
                                Button {withAnimation(.bouncy){minutes = n}} label:{
                                    Text(n == p.lengths[i] ? "Plan · \(n)m":"\(n)m").font(.label(12,.semibold))
                                        .frame(maxWidth:.infinity,minHeight:44).foregroundStyle(minutes == n ? Color.ink:.ash)
                                        .overlay(alignment:.bottom){if minutes == n {Capsule().fill(Color.ink).frame(width:18,height:2)}}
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
                    }.foregroundStyle(Color.ink)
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
            }.resetScrollSurface()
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
                    if j != index || left <= 0 {
                        VStack(alignment:.leading,spacing:5) {
                            HStack {
                                if j < index || left <= 0 {Image(systemName:"checkmark")}
                                Text(steps[j].title)
                                Spacer()
                                Text(duration(Double(steps[j].length))).monospacedDigit()
                            }.small(14)
                            Text(steps[j].cue).font(.label(15)).foregroundStyle(Color.ash)
                        }.frame(maxWidth:.infinity,alignment:.leading).multilineTextAlignment(.leading)
                            .padding(.vertical,8)
                    }
                }
            }.font(.label(14,.bold))
        }.padding(15).background(Color.panel,in:RoundedRectangle(cornerRadius:18))
            .sensoryFeedback(.selection,trigger:index)
    }
}

private struct SessionHeader:View {
    let slot:Int
    let title:String
    let left:Double
    let elapsed:Double
    let share:Int
    let completed:Bool
    @Environment(\.accessibilityReduceMotion) var still
    var scene:Landscape {.forSession(slot)}
    var body:some View {
        LandscapeArt(scene:scene,framing:.featured)
            .overlay(alignment:.bottom) {
                VStack(spacing:2) {
                    Text(completed ? "COMPLETE":left == 0 ? "TIME’S UP":"\(share)% OF TODAY").small(11).tracking(1.3)
                    Text(duration(left)).font(.display(53)).tracking(-1.5)
                        .lineLimit(1).minimumScaleFactor(0.65).monospacedDigit()
                        .contentTransition(.numericText(countsDown:true)).animation(still ? nil:.snappy,value:Int(left))
                    if elapsed > 0 {
                        ProgressView(value:elapsed).tint(.white).frame(width:130)
                            .accessibilityLabel("Session progress")
                    }
                }.foregroundStyle(.white).padding(.bottom,6)
            }.allowsHitTesting(false)
        Text(title).font(.display(21)).tracking(-0.4).lineLimit(2).padding(.horizontal,20)
    }
}
