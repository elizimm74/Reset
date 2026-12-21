import SwiftUI

struct InsightNote:View {
    let icon:String
    let color:Color
    let title:String
    let detail:String
    var body:some View {
        VStack(spacing:8) {
            Image(systemName:icon).foregroundStyle(color).frame(width:20).padding(.top,2)
            VStack(spacing:6) {
                Text(title).font(.label(14,.semibold))
                Text(detail).font(.label(13)).foregroundStyle(Color.ash).fixedSize(horizontal:false,vertical:true)
            }

        }.frame(maxWidth:.infinity).padding(16).background(color.opacity(0.08),in:RoundedRectangle(cornerRadius:18))
    }
}

struct ResetPass:View {
    let p:Profile
    var body:some View {
        VStack(spacing:11) {
            HStack {
                Text("MY RESET").font(.label(10,.bold)).tracking(2)

                Image(systemName:"checkmark.seal.fill").foregroundStyle(Color.leaf)
            }
            Text(p.goal.rawValue).headline(29)
            HStack(spacing:0) {
                passStat("\(p.minutes)","MIN / DAY",.white)
                passStat("3","DAILY ANCHORS",.blueInk)
                passStat("7","PRACTICE STEPS",.violet)
            }

            Text("WHEN IT GETS HARD").font(.label(9,.bold)).tracking(1.5).foregroundStyle(Color.ash)
            Text(p.cue).font(.label(13,.medium)).fixedSize(horizontal:false,vertical:true)
        }.padding(15).background(Color.panel,in:RoundedRectangle(cornerRadius:22))

    }
    func passStat(_ value:String,_ caption:String,_ color:Color)->some View {
        VStack(spacing:5) {
            Text(value).font(.label(22,.bold)).foregroundStyle(color)
            Text(caption).font(.label(8,.bold)).tracking(0.5).foregroundStyle(Color.ash)
        }.frame(maxWidth:.infinity)
    }
}

struct Starter {
    var name:String
    var icon:String
    var task:String
    var details:String
    var move:Move
    var barrier:Barrier
}
let starters = [
    Starter(name:"My phone",icon:"iphone.slash",task:"Silence one noisy app",details:"Pick the app that pulls you in most. In Settings, turn off its notifications for the rest of today.",move:.walk,barrier:.phone),
    Starter(name:"My space",icon:"square.stack.3d.up",task:"Put three things away",details:"Pick one surface. Throw out one scrap, put one thing back and clear a space to work.",move:.stretch,barrier:.overwhelm),
    Starter(name:"My energy",icon:"sun.max",task:"Stand up and stretch",details:"Take a break from your screen. Stand if comfortable, relax your shoulders and gently stretch.",move:.stretch,barrier:.snooze),
    Starter(name:"My focus",icon:"scope",task:"Close distracting tabs",details:"Keep only the tab or notebook you need for the next thing you want to finish.",move:.walk,barrier:.overwhelm),
    Starter(name:"My schedule",icon:"calendar",task:"Protect one time slot",details:"Find a gap in today’s calendar and give it one specific purpose.",move:.walk,barrier:.plans),
    Starter(name:"My inbox",icon:"tray",task:"Clear three messages",details:"Archive three messages that no longer need your attention.",move:.stretch,barrier:.interruptions),
    Starter(name:"My project",icon:"pencil",task:"Write a rough first line",details:"Open a project you’ve been avoiding and add one imperfect sentence.",move:.walk,barrier:.perfection),
    Starter(name:"My habits",icon:"repeat",task:"Set out one cue",details:"Leave a book, notebook or pair of shoes where you’ll see it tomorrow.",move:.yoga,barrier:.bored)
]
extension Profile {
    var days:Int {
        let now = Calendar.current.startOfDay(for:Date())
        return Calendar.current.dateComponents([.day],from:now,to:Calendar.current.date(byAdding:.month,value:6,to:now)!).day ?? 182
    }
    var cue:String { (rule ?? "").clean.isEmpty ? barrier.cue : rule!.clean }
    var practice:[String] {
        let tasks:[String]
        switch skill.clean.lowercased() {
        case "video editing": tasks = ["Trim one clip to its best five seconds.","Cut two clips together on movement.","Time three cuts to a music beat.","Record a voiceover and balance the volume.","Add captions and check them on mute.","Match color and exposure across two shots.","Export a 15-second story and watch it back."]
        case "coding": tasks = ["Print a greeting with a variable.","Write a function that takes a name.","Handle an empty input.","Loop through a list of names.","Add a button to trigger your function.","Try three unusual inputs and fix a bug.","Share a working demo of your program."]
        case "sales": tasks = ["Describe your ideal customer in one sentence.","List three problems they face.","Write one open-ended discovery question.","Record a 20-second pitch.","Practice a reply to one objection.","Rewrite the pitch in half as many words.","Record a mock sales conversation."]
        case "photography": tasks = ["Frame a subject by a window.","Shoot the same scene at three angles.","Move close to capture a texture.","Frame a subject off-center.","Try a silhouette against the light.","Edit your best three photos together.","Arrange three shots to tell one story."]
        case "design": tasks = ["Choose a poster and sketch its layout as boxes.","Rebuild its type hierarchy with one font.","Make a two-color palette from a photo.","Arrange three objects on a grid.","Design a poster using a single shape.","Check readability at thumbnail size and revise.","Save two versions and compare their strongest details."]
        case "public speaking": tasks = ["Record a 20-second introduction.","Say it again with a pause after your name.","Outline a story in three sentences.","Record the story without notes.","Try a slower version and listen for filler words.","Open with a question and end with a clear point.","Give a one-minute talk and write down one improvement."]
        case "cooking": tasks = ["Pick a simple dish and list its ingredients.","Plan the order of the steps and prep your tools.","Practice making a small dressing.","Taste and adjust one seasoning at a time.","Prepare one component of your dish.","Plan how to serve everything together.","Make the dish and write down one change for next time."]
        case "piano": tasks = ["Find middle C and its neighbors.","Play five notes slowly with one hand.","Try the same notes with the other hand.","Keep a steady four-count rhythm.","Learn two bars of a melody.","Practice the hardest transition slowly.","Record one run and listen back."]
        default: tasks = skills.first(where:{$0.name.lowercased() == skill.clean.lowercased() && !$0.lessons.isEmpty})?.lessons ?? ["Pick a short example of \(titles[2]) you admire. Identify one technique.","Follow an example once, then try it from memory.","Find the hardest part and repeat it three times.","Try the same technique with a different subject.","Make a small version without instructions.","Compare it with your first attempt. Improve one detail.","Save your best attempt and choose what to tackle next."]
        }
        let advanced = level == "Already practicing"
        let mid = level == "Some experience"
        return tasks.enumerated().map { idx,item in
            if advanced {return item+" Try a second version with one new constraint."}
            if mid && idx%2 == 0 {return item+" Try it without a tutorial."}
            return item
        }
    }
}
struct Dial:View {
    var value:Double
    var title:String
    var caption:String
    var color:Color = .white
    var body:some View {
        ZStack {
            Canvas {ctx,s in
                ctx.translateBy(x:s.width/2,y:s.height/2)
                for i in 0..<90 {
                    let major = i%5==0
                    let rect = CGRect(x:-1.6,y:-s.height/2,width:3.2,height:major ? 27:15)
                    ctx.fill(Path(roundedRect:rect,cornerRadius:1.6),with:.color(Double(i)<90*value ? color:.line))
                    ctx.rotate(by:.degrees(4))
                }
            }
            VStack(spacing:3) {
                Text(title).headline(48).minimumScaleFactor(0.5).lineLimit(1).monospacedDigit().contentTransition(.numericText())
                Text(caption).small(15).foregroundStyle(Color.ash)
            }.padding(37)
        }.aspectRatio(1,contentMode:.fit).frame(maxWidth:218)
    }
}
struct MiniSession:View {
    var starter:Starter
    @Binding var end:Date?
    var body:some View {
        TimelineView(.periodic(from:.now,by:1)){ctx in
            let remaining = max(0,end?.timeIntervalSince(ctx.date) ?? 60)
            VStack(spacing:18) {
                Dial(value:remaining/60,title:duration(remaining),caption:remaining<=0 ? "Time’s up": end == nil ? "One minute":"In progress")
                if end == nil {
                    Button {end = .now.addingTimeInterval(60)} label:{
                        Label("Start one minute",systemImage:"play.fill").font(.label(16,.semibold)).foregroundStyle(Color.leaf).padding(.horizontal,20).padding(.vertical,13).background(Color.mintWash,in:Capsule())
                    }
                }
            }
        }.frame(maxWidth:.infinity)
    }
}
struct Week:View {
    var p:Profile
    @State var selected = 0
    var body:some View {
        VStack(spacing:20) {
            HStack {
                ForEach(0..<7) { i in
                    Button {
                        withAnimation(.snappy){selected = i}
                    } label:{
                        Text("\(i+1)").font(.label(16,.semibold)).frame(maxWidth:.infinity,minHeight:46)
                            .foregroundStyle(selected == i ? Color.night:.ink)
                            .background(selected == i ? Color.violet:.panel,in:Capsule())
                    }.accessibilityLabel("Day \(i+1)")
                }
            }
            VStack(spacing:12) {
                Text("DAY \(selected+1)   /   \(p.lengths[2]) MIN").small(12).foregroundStyle(Color.leaf)
                Text(p.practice[selected]).headline(24).id(selected).transition(.push(from:.trailing)).fixedSize(horizontal:false,vertical:true)
            }.padding(22).frame(maxWidth:.infinity).background(Color.mintWash,in:RoundedRectangle(cornerRadius:23))
        }
    }
}
struct Comparison:View {
    let p:Profile
    @State var active = false
    @Environment(\.accessibilityReduceMotion) var still
    var body:some View {
        VStack(spacing:20){
            ForEach(0..<3) {i in
                VStack(spacing:9){
                    HStack {
                        Image(systemName:icons[i]).foregroundStyle(hues[i])
                        Text(p.titles[i]).font(.label(16,.medium))

                        Text((Double(p.lengths[i]*p.days)/60).formatted(.number.precision(.fractionLength(0...1)))+" h").font(.label(16,.bold))
                    }
                    GeometryReader {g in
                        Capsule().fill(Color.panel)
                        Capsule().fill(lights[i]).frame(width:g.size.width*(active ? CGFloat(p.lengths[i])/CGFloat(p.lengths.max()!) : 0.01))
                    }.frame(height:10)
                }
            }
        }.onAppear{withAnimation(still ? nil:.smooth(duration:0.7)){active = true}}
    }
}
struct AlertSample:View {
    let p:Profile
    var body:some View {
        VStack(spacing:10) {
            ForEach(p.order,id:\.self){i in
                HStack {
                    Badge(icon:icons[i],color:hues[i],side:42)
                    VStack(spacing:4) {
                        HStack {
                            Text(labels[i]).font(.label(16,.semibold))

                            Text(clock(p.times[i])).font(.label(12))
                        }
                        Text("\(p.titles[i]) · \(p.lengths[i]) min").font(.label(14))
                    }
                }.padding(15).background(Color.panel,in:RoundedRectangle(cornerRadius:19))
            }
        }
    }
}
