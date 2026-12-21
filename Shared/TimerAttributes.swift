import ActivityKit
import AppIntents
import Foundation

struct TimerAttributes: ActivityAttributes {
    let token:String
    let slot:Int
    struct ContentState:Codable,Hashable {
        let title:String
        let end:Date?
        let total:Double
        let remaining:Double
    }
}

struct ToggleResetTimer: LiveActivityIntent {
    static var title: LocalizedStringResource = "Pause or resume Reset timer"
    static var isDiscoverable:Bool = false
    @Parameter(title:"Session") var token:String
    @Parameter(title:"Resume") var resume:Bool
    init() {}
    init(_ token:String,resume:Bool) {self.token=token;self.resume=resume}
    @MainActor func perform() async throws -> some IntentResult {
        #if !WIDGET
        let store = Store.running ?? Store()
        store.refresh()
        if let s = store.data.session, s.token == token, (s.started == nil) == resume, s.left(Date()) > 0 {
            store.timer(s.slot)
        }
        await store.liveTask?.value
        #endif
        return .result()
    }
}
