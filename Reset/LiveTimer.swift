import ActivityKit
import Foundation

extension Store {
    @MainActor static weak var running:Store?
    func syncLiveTimer() {
        guard liveEnabled else { return }
        let prior = liveTask
        let session = data.session
        let title = session.map{profile.titles[$0.slot]} ?? ""
        liveTask = Task { @MainActor in
            await prior?.value
            typealias Live = Activity<TimerAttributes>
            let current = Live.activities
            let valid = session.flatMap{$0.left(Date()) > 0 ? $0:nil}
            let match = current.first { $0.attributes.token == valid?.token }
            for item in current where item.id != match?.id {
                await item.end(nil,dismissalPolicy:.immediate)
            }
            guard let s = valid, let token = s.token else {return}
            let end = s.started?.addingTimeInterval(s.remaining)
            let state = TimerAttributes.ContentState(title:title,end:end,total:s.total ?? s.remaining,remaining:s.remaining)
            let content = ActivityContent(state:state,staleDate:end)
            if let match {await match.update(content)}
            else if ActivityAuthorizationInfo().areActivitiesEnabled {
                do {
                    _ = try Live.request(attributes:TimerAttributes(token:token,slot:s.slot),content:content,pushType:nil)
                } catch {print("Live Activity unavailable",error.localizedDescription)}
            }
        }
    }
}
