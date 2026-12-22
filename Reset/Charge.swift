import Foundation

/// Tor's 0 to 100 number. Onboarding answers set where each day starts and
/// finished to-dos, chores and challenges fill the rest.
enum Charge {
    // The day holds more points than it needs, so one miss never rules out 100.
    static let full = 75
    static let session = 20, challenge = 8, chore = 6, journal = 6, task = 4

    static let feelings = ["Okay, mostly","Restless","Scattered","Behind","Drained"]
    static let choreOptions = ["Make the bed","Do the dishes","Tidy one surface","Do some laundry","Take out the trash","Water the plants","Wipe the counters","Prep a meal"]
    static let defaultChores = ["Make the bed","Do the dishes","Tidy one surface"]

    static func start(scrollMinutes:Int?,feeling:String?) -> Int {
        let hours = Double(scrollMinutes ?? 120)/60
        let weight = feeling.flatMap{feelings.firstIndex(of:$0)} ?? 1
        return min(60,max(15,Int((62-hours*4-Double(weight)*3).rounded())))
    }
    static func level(start:Int,points:Int) -> Int {
        let share = min(1,max(0,Double(points)/Double(full)))
        return min(100,start+Int((Double(100-start)*share).rounded()))
    }
    /// What one item adds, for the “+12%” labels.
    static func worth(_ points:Int,start:Int) -> Int {
        max(1,Int((Double(100-start)*Double(points)/Double(full)).rounded()))
    }
    static func mood(_ level:Int) -> String {
        switch level {
        case ..<25: "Tor’s running low."
        case ..<45: "Tor’s waking up."
        case ..<65: "Tor’s feeling lighter."
        case ..<85: "Tor’s glowing."
        case ..<100: "So close."
        default: "Tor made it to the top!"
        }
    }
}
