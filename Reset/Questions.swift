import SwiftUI

extension Setup {
    @ViewBuilder var discover:some View {
        switch step {
        case 1:
            heading("What needs a reset right now?","Pick one. We’ll give you something you can do in a minute.")
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:8){
                ForEach(starters.indices,id:\.self){i in
                    let on = p.starter == i
                    let item = starters[i]
                    Button {
                        if p.starter != i {
                            end = nil
                            draft.starter.wrappedValue = i
                            draft.move.wrappedValue = item.move
                            draft.barrier.wrappedValue = item.barrier
                            draft.rule.wrappedValue = nil
                        }
                    } label:{
                        let accent = [Color.blueInk,.violet,.white,.leaf][i%4]
                        VStack(spacing:6) {
                            Image(systemName:item.icon).font(.system(size:21,weight:.medium))
                                .foregroundStyle(on ? Color.night:accent)
                            Text(item.name).headline(21)
                        }.padding(12).frame(maxWidth:.infinity,minHeight:72)
                            .foregroundStyle(on ? Color.night:.ink)
                            .background(on ? accent:Color.panel,in:RoundedRectangle(cornerRadius:20))
                            .overlay(alignment:.topTrailing) {
                                if on {
                                    Image(systemName:"checkmark.circle.fill").foregroundStyle(Color.night)
                                        .padding(10).transition(.scale.combined(with:.opacity))
                                }
                            }
                    }.accessibilityLabel(item.name).accessibilityAddTraits(on ? .isSelected:[])
                }
            }.animation(.bouncy,value:p.starter).sensoryFeedback(.selection,trigger:p.starter)
        case 2:
            heading(starter.task+".",starter.details)
            MiniSession(starter:starter,end:$end).padding(.top,18)
        case 3:
            let finished = store.tasks(for:store.id).contains { $0.title == starter.task && $0.done }
            heading(finished ? "One thing down." : "Try a lighter day.",finished ? "You did it. That first task is checked off in Today." : "Here’s a 15-minute routine you can start with.")
            if finished {Label(starter.task,systemImage:"checkmark.circle.fill").foregroundStyle(Color.leaf).font(.label(16,.medium))}
            Text("Your 15-minute plan").headline(23).padding(.top,10)
            ForEach(0..<3){i in
                HStack {
                    Badge(icon:icons[i],color:hues[i],side:42)
                    Text([p.move.rawValue,p.focus.clean.isEmpty ? "Finish one open task":p.focus,p.skill.clean.isEmpty ? "Practice a skill":p.skill][i]).font(.label(16,.medium))

                    Text("5 min").foregroundStyle(Color.ash)
                }
            }
        case 4:
            heading("What do you want more time for?")
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:8) {
                ForEach(Goal.allCases,id:\.self){goal in
                    choice(goal.rawValue,goal.icon,p.goal==goal){draft.goal.wrappedValue = goal}
                }
            }
            InsightNote(icon:p.goal.icon,color:landscape.accent,title:"Your plan changes with you",detail:p.goal == .routine ? "Movement, focused work and practice get equal time." : "We’ll give your priority the biggest block, with two smaller sessions around it.")
        case 5:
            let mins = p.screenMinutes ?? 120
            heading("How much of your day goes to scrolling?","Use your best estimate. You can check Screen Time in Settings.")
            Dial(value:Double(mins)/600,title:"\(mins/60)h \(mins%60)m",caption:"per day").frame(maxWidth:.infinity).padding(.top,16)
            Slider(value:Binding(get:{Double(p.screenMinutes ?? 120)},set:{ n in
                draft.screenMinutes.wrappedValue = Int(n)
                if n>0 && (p.redirect ?? 30)>Int(n) {draft.redirect.wrappedValue = Int(n)}
            }),in:0...600,step:30).sensoryFeedback(.selection,trigger:mins)
            HStack {Text("None");Spacer();Text("10 hours")}.foregroundStyle(Color.ash).small()
            Text("That’s \(Double(mins)*7/60, specifier:"%.1f") hours each week.").headline(21)
        case 6:
            let n = p.redirect ?? 30
            heading(p.screenMinutes == 0 ? "What can you set aside?" : "How much time can you reclaim?","Start with an amount you can keep on a busy day.")
            Text("\(n) min").headline(50).contentTransition(.numericText()).foregroundStyle(landscape.accent).padding(.top,28)
            let values = [15,30,45,60,90].filter{p.screenMinutes == 0 || $0 <= (p.screenMinutes ?? 120)}
            HStack {
                ForEach(values,id:\.self){num in
                    Button {withAnimation{draft.redirect.wrappedValue = num}} label:{
                        Text("\(num)").font(.label(16,.bold)).frame(maxWidth:.infinity,minHeight:48).foregroundStyle(n==num ? Color.night:.ink).background(n==num ? Color.white:.panel,in:Capsule())
                    }.accessibilityLabel("\(num) minutes")
                }
            }
            if p.screenMinutes != 0 {
                let total = max(p.screenMinutes ?? 120,n)
                GeometryReader {g in
                    HStack(spacing:0){
                        Rectangle().fill(landscape.accent).frame(width:g.size.width*CGFloat(n)/CGFloat(total))
                        Rectangle().fill(Color.line)
                    }.clipShape(Capsule())
                }.frame(height:16).padding(.top,20)
                HStack {Text("\(n) min for you").foregroundStyle(landscape.accent); Spacer();Text("\(total-n) min scrolling").foregroundStyle(Color.ash)}.small(14)
            }
        default:
            let n = p.minutes
            heading("Your week, rebalanced.")
            Text((Double(n)*7/60).formatted(.number.precision(.fractionLength(0...2)))+" hours").headline(47).foregroundStyle(Color.leaf)
            Text("That’s \(n) minutes a day for a week. Here’s how we’d split the time for your goal.").foregroundStyle(Color.ash)
            WeekChart(p:p)
            ForEach(0..<3){i in
                HStack {
                    Circle().fill(lights[i]).frame(width:10)
                    Text(labels[i])

                    Text("\(p.lengths[i]*7) min").font(.label(16,.semibold))
                }
            }
            InsightNote(icon:"arrow.triangle.swap",color:.blueInk,title:"Your weekly target",detail:"This is a target based on your \(n)-minute choice. Reset helps you schedule it and track what you actually finish.")
        }
    }

    @ViewBuilder var build:some View {
        switch step {
        case 8:
            heading("What usually gets in the way?")
            VStack(spacing:5) {
                ForEach(Barrier.allCases,id:\.self){b in
                    choice(b.rawValue,b.icon,p.barrier==b) {
                        if p.barrier != b {
                            if p.barrier == .plans && p.times[2] == 990 {draft.times[2].wrappedValue = 1140}
                            if b == .plans && p.times[2] == 1140 {draft.times[2].wrappedValue = 990}
                            draft.barrier.wrappedValue = b
                            draft.rule.wrappedValue = nil
                        }
                    }
                }
            }
        case 9:
            heading("Make a rule for that moment.","We’ll show this before \(labels[p.barrier.slot].lowercased()). Tap the rule to make it yours.")
            VStack(spacing:18){
                Image(systemName:p.barrier.icon).font(.system(size:32)).foregroundStyle(Color.white)
                Text(p.barrier.title).font(.display(24))
                TextField("My rule",text:Binding(get:{p.rule ?? p.barrier.cue},set:{draft.rule.wrappedValue = String($0.prefix(160))}),axis:.vertical).lineLimit(2...6).font(.label(17,.medium)).focused($typing)

                Button("Use suggested rule"){draft.rule.wrappedValue = nil;typing = false}.font(.label(14,.medium)).foregroundStyle(Color.leaf)
            }.padding(22).frame(maxWidth:.infinity).background(Color.mintWash,in:RoundedRectangle(cornerRadius:24))
        case 10:
            heading("When does your day start?","\(p.move.rawValue) · \(p.lengths[0]) minutes")
            TimeChoice(label:"Wake time",minutes:draft.times[0],prominent:true)
            SoundPicker(profile:draft)
        case 11:
            heading("Start with movement.","You have \(p.lengths[0]) minutes at \(clock(p.times[0])).")
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:7){
                ForEach(Move.allCases,id:\.self){m in
                    choice(m.rawValue,m.icon,p.move==m){draft.move.wrappedValue = m}
                }
            }
            Text("Where?").headline(21)
            FlowChips(examples:["At home","At the gym","Outdoors","At school","At work","At the park","At a studio","Somewhere else"],value:optional(draft.place))
        case 12:
            heading("What needs your full attention?","Choose a project for your \(p.lengths[1])-minute work session.")
            field("My project",draft.focus,p.goal.focus+["Write a book","Apply for jobs","Learn a language","Plan my week","Organize files","Edit a video","Prep a presentation","Read a chapter","Research a topic","Write a proposal","Clear my inbox"])
        case 13:
            heading("How will you start?","Set the first action for “\(p.titles[1])”.")
            field("My first action",optional(draft.nextAction),["Open my notes","Write an outline","Clear my desk","Make a checklist","Set a deadline","Read the brief","Open my editor","Draft a paragraph","Gather materials","List three ideas"])
            HStack {
                Image(systemName:"play.circle.fill").font(.largeTitle).foregroundStyle(hues[1])
                VStack(spacing:6) {
                    Text("\(clock(p.times[1])) · \(p.lengths[1]) min").small().foregroundStyle(Color.ash)
                    Text((p.nextAction ?? "").clean.isEmpty ? p.titles[1] : p.nextAction!).headline(21)
                }

            }.padding(.vertical,22).tile()
        case 14:
            heading("Pick a skill to practice.","We’ll build your first seven sessions.")
            field("Choose below or type your own",draft.skill)
            SkillGrid(value:draft.skill).onChange(of:p.skill){typing = false}
        case 15:
            heading("Where are you starting with \(p.titles[2])?")
            pick(["Just starting","Some experience","Already practicing"],["circle","circle.lefthalf.filled","circle.fill"],draft.level)
            Text("What would you like to accomplish?").headline(22).padding(.top,16)
            field("Optional milestone",optional(draft.milestone),["Make a portfolio","Finish a project","Share my work","Practice daily","Teach a friend","Record a demo","Enter a contest","Pass an exam"])
        default:
            heading("Your first week of \(p.titles[2]).","Tap a day to see its exercise. Today’s exercise will appear in Focus.")
            Week(p:p)
            if let goal = p.milestone,!goal.clean.isEmpty {Label(goal,systemImage:"flag.fill").foregroundStyle(Color.ash)}
        }
    }
    @ViewBuilder var finish:some View {
        switch step {
        case 17:
            heading("Make the time fit.","Your goal is to \(p.goal.rawValue.lowercased()). Choose a daily time budget.")
            Budget(p:draft).padding(.top,12)
            if p.minutes != p.redirect {Text("You chose \(p.redirect ?? 30) minutes earlier. This plan uses \(p.minutes) minutes.").foregroundStyle(Color.ash)}
        case 18:
            heading("Put it on the clock.","Tap a start time to fit each block around your day.")
            Schedule(p:draft)
            if p.barrier == .plans {Label("Try practicing before you go out.",systemImage:"moon").foregroundStyle(Color.ash)}
        case 19:
            heading("End with one question.","Choose a nightly journal prompt.")
            pick(["What went well?","What distracted me?","What did I learn?","What will I do tomorrow?","What felt difficult?","What gave me energy?","What am I grateful for?","What can I simplify?"],["sun.max","scope","book","arrow.turn.down.right","mountain.2","bolt","heart","minus.circle"],draft.checkIn)
            field("First name (optional)",draft.name,limit:18)
        case 20:
            heading("Want a nudge at the right time?")
            AlertSample(p:p)
            if p.wakeAlarm == true {Text("Your daily alarm is separate from these reminders.").font(.label(13)).foregroundStyle(Color.blueInk)}
            Text("Allow notifications for reminders and timers. You can change them anytime in Plan.").foregroundStyle(Color.ash)
        case 21:
            heading("Small sessions. A bigger life.")
            Text((Double(p.minutes*p.days)/60).formatted(.number.precision(.fractionLength(0...1)))+" hours").headline(53).foregroundStyle(Color.leaf)
            Text("If you complete all three sessions for \(p.days) days, here’s how much time you’ll spend on each.").foregroundStyle(Color.ash)
            Comparison(p:p).padding(.top,20)
        default:
            heading(p.name.clean.isEmpty ? "Your day is ready." : "Your day is ready, \(p.name.clean).","\(p.minutes) minutes · 3 sessions")
            PlanList(p:p)
            Text("First practice").small(15).foregroundStyle(Color.ash)
            Text(p.practice[0]).headline(21)
            Button("Adjust schedule"){go(18)}.foregroundStyle(landscape.accent).font(.label(16,.semibold)).frame(minHeight:44)
            ResetPass(p:p)
            WeekInvite(profile:p)
        }
    }
}

struct WeekChart:View {
    let p:Profile
    @State var shown = false
    @Environment(\.accessibilityReduceMotion) var still
    var body:some View {
        HStack(alignment:.bottom,spacing:7) {
            ForEach(0..<7){day in
                VStack(spacing:8) {
                    VStack(spacing:2) {
                        ForEach(0..<3){i in
                            Rectangle().fill(lights[i]).frame(height:106*CGFloat(p.lengths[i])/CGFloat(p.minutes))
                        }
                    }.clipShape(RoundedRectangle(cornerRadius:10))
                        .scaleEffect(x:1,y:shown ? 1:0.02,anchor:.bottom).animation(still ? nil:.smooth(duration:0.4).delay(Double(day)*0.06),value:shown)
                    Text(["M","T","W","T","F","S","S"][day]).small().foregroundStyle(Color.ash)
                }
            }
        }.padding(.vertical,12).onAppear{shown = true}
    }
}

struct SkillGrid:View {
    @Environment(\.landscapeScene) private var scene
    @Binding var value:String
    @State private var category = "All"
    @State private var search = ""
    var body:some View {
        VStack(spacing:7) {
            HStack {
                Image(systemName:"magnifyingglass").foregroundStyle(Color.ash)
                TextField("Search \(skills.count) skills",text:$search).submitLabel(.search)
                if !search.isEmpty {Button {search = ""} label:{Image(systemName:"xmark.circle.fill")}.accessibilityLabel("Clear search")}
            }.font(.label(14)).tile()
            ScrollView(.horizontal,showsIndicators:false) {
                HStack {
                    ForEach(["All","Creative","Tech","Music","Career","Life"],id:\.self){ name in
                        Button {category = name; search = ""} label:{
                            Text(name).small(12).padding(.horizontal,13).frame(height:34)
                                .foregroundStyle(category == name ? Color.black:.ink)
                                .background(category == name ? scene.accent:Color.panel,in:Capsule()).frame(height:44)
                        }
                    }
                }
            }
            let filtered = skills.filter {search.clean.isEmpty ? category == "All" || $0.group == category : $0.name.localizedCaseInsensitiveContains(search.clean)}
            if filtered.isEmpty {
                Button("Use “\(search.clean.prefix(44))” as my skill"){value = String(search.clean.prefix(44));search = ""}.foregroundStyle(Color.leaf).frame(minHeight:44)
            }
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:7){
                ForEach(filtered,id:\.name){skill in
                    let on = value == skill.name
                    Button {value = skill.name} label:{
                        HStack(spacing:7) {
                            Image(systemName:on ? "checkmark.circle.fill":skill.icon)
                                .foregroundStyle(on ? Color.night:skill.color).frame(width:19)
                                .contentTransition(.symbolEffect(.replace)).symbolEffect(.bounce,value:on)
                            Text(skill.name).font(.label(13,.medium)).multilineTextAlignment(.center)

                        }.padding(.horizontal,10).frame(maxWidth:.infinity,minHeight:46)
                            .foregroundStyle(on ? Color.night:.ink)
                            .background(on ? scene.accent:Color.panel,in:RoundedRectangle(cornerRadius:13))

                    }.accessibilityLabel(skill.name).accessibilityAddTraits(on ? .isSelected:[])
                }
            }.animation(.snappy, value:category).animation(.snappy,value:value)
        }.sensoryFeedback(.selection,trigger:category)
    }
}
struct Skill {
    let name,icon,group:String
    let lessons:[String]
    var color:Color {
        switch group {case "Creative":.violet;case "Tech":.blueInk;case "Music":.pink;case "Career":.white;default:.leaf}
    }
    init(_ name:String,_ icon:String,_ group:String,_ lessons:[String] = []) {
        self.name=name;self.icon=icon;self.group=group;self.lessons=lessons
    }
}
let skills:[Skill] = [
    Skill("Video editing", "film", "Creative"),
    Skill("Coding", "chevron.left.forwardslash.chevron.right", "Tech"),
    Skill("Sales", "chart.line.uptrend.xyaxis", "Career"),
    Skill("Photography", "camera", "Creative"),
    Skill("Piano", "pianokeys", "Music"),
    Skill("Design", "paintbrush", "Creative"),
    Skill("Public speaking", "mic", "Career"),
    Skill("Cooking", "fork.knife", "Life"),
    Skill("Drawing", "pencil", "Creative", ["Sketch a mug.", "Draw its outline without lifting your pencil.", "Add shadows.", "Draw its reflection.", "Try a different angle.", "Draw it from memory.", "Compare both sketches and refine one."]),
    Skill("Writing", "text.book.closed", "Creative", ["Describe a strange place.", "Invent a visitor.", "Give them a secret.", "Write two lines of dialogue.", "Add a twist.", "Cut ten words.", "Read your scene aloud."]),
    Skill("Animation", "play.square", "Creative", ["Sketch a ball.", "Draw its landing.", "Add a midpoint.", "Adjust spacing for speed.", "Squash it on impact.", "Loop the bounce.", "Play it back and fix one frame."]),
    Skill("Filmmaking", "video", "Creative", ["Plan a three-shot story.", "Film a wide shot.", "Capture a close-up.", "Record ambient sound.", "Cut the shots together.", "Adjust pacing.", "Screen your short film."]),
    Skill("Painting", "paintpalette", "Creative", ["Mix two colors.", "Make five shades.", "Block in a horizon.", "Add a silhouette.", "Add highlights.", "Paint the scene at night.", "Compare the two palettes."]),
    Skill("3D modeling", "cube", "Creative", ["Place a cube.", "Scale it into a tabletop.", "Add a cylinder leg.", "Duplicate the legs.", "Bevel the edges.", "Add wood color.", "Render your table."]),
    Skill("Copywriting", "doc.text", "Career", ["Pick a product.", "Name its reader.", "List three benefits.", "Draft five headlines.", "Write a call to action.", "Remove vague words.", "Assemble a short ad."]),
    Skill("Marketing", "megaphone", "Career", ["Define an audience.", "List three needs.", "Choose one channel.", "Draft a post.", "Make a visual.", "Pick a success measure.", "Plan a second post."]),
    Skill("Leadership", "person.3", "Career", ["Choose a team goal.", "Write a clear brief.", "Assign roles on paper.", "List blockers.", "Draft a check-in question.", "Practice giving feedback.", "Outline a retrospective."]),
    Skill("Negotiation", "bubble.left.and.bubble.right", "Career", ["Outline a mock deal.", "Set a walk-away point.", "List shared goals.", "Write an opening offer.", "Practice a counteroffer.", "Draft a compromise.", "Summarize agreed terms."]),
    Skill("Interviewing", "person.crop.circle", "Career", ["Choose a job description.", "List matching strengths.", "Outline a challenge.", "Describe your actions.", "Quantify the outcome.", "Record your answer.", "Shorten it to one minute."]),
    Skill("Entrepreneurship", "lightbulb", "Career", ["Name a customer problem.", "Describe a buyer.", "List alternatives.", "Sketch a solution.", "Draft a customer question.", "Outline a small test.", "Define a reason to keep going."]),
    Skill("Python", "terminal", "Tech", ["Print a name.", "Store a number.", "Write an if statement.", "Loop over a list.", "Define a function.", "Count words in a sentence.", "Test an empty sentence."]),
    Skill("Web design", "globe", "Tech", ["Sketch a page.", "Write a heading in HTML.", "Style a button.", "Add navigation.", "Build a flexible layout.", "Test a narrow screen.", "Check keyboard navigation."]),
    Skill("App building", "iphone", "Tech", ["Sketch one screen.", "Create a view.", "Add a button.", "Store a count.", "Show a list.", "Save a preference.", "Try the app on a simulator."]),
    Skill("Spreadsheets", "tablecells", "Tech", ["Create a sample table.", "Format dates.", "Sum a column.", "Filter the rows.", "Calculate an average.", "Chart a trend.", "Check formulas with a new row."]),
    Skill("SQL", "cylinder", "Tech", ["Inspect a sample table.", "Select two columns.", "Filter rows.", "Sort results.", "Count records.", "Group by category.", "Join two sample tables."]),
    Skill("Data analysis", "chart.bar", "Tech", ["Choose a sample dataset.", "Write a question.", "Spot missing values.", "Calculate a median.", "Compare two groups.", "Plot a chart.", "Write a finding with one limitation."]),
    Skill("Guitar", "guitars", "Music", ["Name the strings.", "Tune each string.", "Play E minor.", "Practice a slow strum.", "Learn A minor.", "Switch chords slowly.", "Record four bars."]),
    Skill("Singing", "music.mic", "Music", ["Hum a comfortable note.", "Match a piano note.", "Echo three notes.", "Tap a verse rhythm.", "Sing one phrase softly.", "Record the phrase.", "Listen for timing."]),
    Skill("Beat making", "waveform", "Music", ["Choose a tempo.", "Place a kick.", "Add a snare.", "Layer hi-hats.", "Vary the last beat.", "Add a bass note.", "Export an eight-bar loop."]),
    Skill("Songwriting", "music.note", "Music", ["Choose a theme.", "Write a hook.", "Find three rhymes.", "Hum a melody.", "Write a verse.", "Contrast the chorus.", "Record a voice memo."]),
    Skill("Drums", "metronome", "Music", ["Tap quarter notes.", "Alternate hands.", "Count eighth notes.", "Accent two and four.", "Add a foot pulse.", "Try a short fill.", "Play eight steady bars."]),
    Skill("Music theory", "music.quarternote.3", "Music", ["Name the notes of C major.", "Count half steps.", "Identify a third.", "Build a triad.", "Compare major and minor.", "Write four chords.", "Play the progression."]),
    Skill("Spanish", "character.bubble", "Life", ["Say a greeting in Spanish.", "Introduce yourself.", "Count to ten.", "Name five foods.", "Ask for directions.", "Order a drink.", "Record a short introduction."]),
    Skill("French", "text.bubble", "Life", ["Practice bonjour and salut.", "Say your name in French.", "Name five objects.", "Count to twenty.", "Ask the time.", "Practice a café order.", "Act out a café conversation."]),
    Skill("Chess", "square.grid.3x3", "Life", ["Set up the board.", "Practice knight moves.", "Find a fork.", "Identify a pin.", "Solve a mate in one.", "Play a short game.", "Review one missed tactic."]),
    Skill("Gardening", "leaf", "Life", ["Choose a plant.", "Check its light needs.", "Map a sunny spot.", "Choose a pot.", "Check drainage.", "Plan watering checks.", "Start a growth log."]),
    Skill("Journaling", "book", "Life", ["Record a moment.", "Describe a feeling.", "List three highlights.", "Write a question.", "Answer it honestly.", "Spot a pattern.", "Choose a habit for next week."]),
    Skill("Organization", "tray", "Life", ["Choose a drawer.", "Sort by use.", "Remove one duplicate.", "Group small items.", "Label a section.", "Test the layout.", "Reset the drawer in a minute."]),
    Skill("Baking", "birthday.cake", "Life", ["Choose a recipe.", "List ingredients.", "Compare measuring tools.", "Plan the mixing order.", "Check pan size.", "Outline the timing.", "Make a baking checklist."]),
    Skill("Sign language", "hand.raised", "Life", ["Choose a local sign language course.", "Learn a greeting.", "Practice your name.", "Learn numbers one to five.", "Practice a question.", "Follow a short signed clip.", "Record a short greeting."]),
]
