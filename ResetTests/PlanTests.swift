import XCTest
import UIKit
import SwiftUI
import AVFoundation
@testable import Reset

final class PlanTests: XCTestCase {
    func testBatteryFollowsEditedAnswers() {
        var p = Profile()
        p.starter = 2
        XCTAssertEqual(p.expression(at:1),.sleepy)
        p.starter = 3
        XCTAssertEqual(p.expression(at:1),.focused)
        p.move = .yoga
        XCTAssertEqual(p.expression(at:11),.calm)
        p.move = .dance
        XCTAssertEqual(p.expression(at:11),.love)
        p.barrier = .snooze
        XCTAssertEqual(p.expression(at:8),.sleepy)
        p.skill = "Python"
        XCTAssertEqual(p.expression(at:14),.focused)
        p.skill = "Guitar"
        XCTAssertEqual(p.expression(at:14),.love)
        XCTAssertEqual(p.expression(at:22),.cheering)
    }

    func testPersonalizedShares() {
        for goal in Goal.allCases {
            for minutes in stride(from:15,through:120,by:5) {
                var profile = Profile()
                profile.minutes = minutes
                profile.goal = goal
                XCTAssertEqual(profile.shares.reduce(0,+),100)
                for i in 0..<3 {
                    XCTAssertEqual(Double(profile.shares[i]),100*Double(profile.lengths[i])/Double(minutes),accuracy:1)
                }
            }
        }
    }

    func testBrandFonts() throws {
        for (file, name) in ResetType.families {
            XCTAssertNotNil(Bundle.main.url(forResource:file,withExtension:"ttf"))
            XCTAssertNotNil(Bundle.main.url(forResource:file+"-OFL",withExtension:"txt"))
            XCTAssertEqual(try XCTUnwrap(UIFont(name:name,size:16)).fontName,name)
        }
    }

    func testLandscapeResources() throws {
        for scene in Landscape.allCases {
            XCTAssertNotNil(UIImage(named:"Setup"+scene.rawValue))
            let image = try XCTUnwrap(UIImage(named:scene.rawValue),scene.rawValue)
            XCTAssertEqual(image.size.height/image.size.width,0.70,accuracy:0.001)
        }
        for weight in [Font.Weight.regular,.medium,.semibold,.bold] {
            let name = ResetType.face(weight)
            let font = try XCTUnwrap(UIFont(name:name,size:16),name)
            XCTAssertEqual(font.familyName,"Bricolage Grotesque")
        }
    }

    func testSoundResourcesAndWeek() throws {
        for tone in Tone.allCases {
            let url = try XCTUnwrap(Bundle.main.url(forResource:tone.file,withExtension:nil))
            let player = try AVAudioPlayer(contentsOf:url)
            XCTAssertEqual(player.duration,3,accuracy:0.1)
        }
        let key = UUID().uuidString
        let defaults = UserDefaults(suiteName:key)!
        defer {defaults.removePersistentDomain(forName:key)}
        let s = Store(defaults:defaults)
        s.commit(Profile(tone:.orbit))
        XCTAssertEqual(Store(defaults:defaults).profile.tone,.orbit)
        for i in 0..<3 {s.toggle(i)}
        XCTAssertTrue(s.resetWeek[0])
        s.toggle(1)
        XCTAssertFalse(s.resetWeek[0])
        s.toggle(1)
        s.refresh(Calendar.current.date(byAdding:.day,value:7,to:s.today)!)
        XCTAssertFalse(s.resetWeek.contains(true))
    }
    func testSkillPlans() {
        XCTAssertEqual(Set(skills.map(\.name)).count,40)
        for skill in skills {
            let p = Profile(skill:skill.name)
            XCTAssertEqual(Set(p.practice).count,7)
            XCTAssertFalse(p.practice.first!.contains("Pick a short example"))
            XCTAssertEqual(p.tip(2,day:6),p.practice[6])
        }
        for i in starters.indices {
            let p = Profile(starter:i,barrier:starters[i].barrier,move:starters[i].move)
            XCTAssertEqual(try? JSONDecoder().decode(Profile.self,from:JSONEncoder().encode(p)),p)
        }
    }
    func testRewardsAndCustomTimerPersist() {
        let key = UUID().uuidString
        let defaults = UserDefaults(suiteName:key)!
        defer {defaults.removePersistentDomain(forName:key)}
        let s = Store(defaults:defaults)
        s.commit(Profile())
        let challenge = s.dailyChallenges[0].id
        s.toggleChallenge(challenge)
        XCTAssertEqual(s.xp,10)
        s.toggleChallenge(challenge)
        XCTAssertEqual(s.xp,0)
        s.toggleChallenge(challenge)
        for i in 0...2 {s.toggle(i)}
        s.save(Entry(text:"A useful day"),for:s.id)
        XCTAssertEqual(s.xp,100)
        s.save(Entry(text:"Edited reflection"),for:s.id)
        XCTAssertEqual(s.xp,100)
        s.timer(0,minutes:25)
        s.timer(0)
        let restored = Store(defaults:defaults)
        XCTAssertEqual(restored.xp,100)
        XCTAssertEqual(restored.data.session?.total,1500)
        XCTAssertNil(restored.data.session?.started)
        restored.timer(1,minutes:5)
        XCTAssertEqual(restored.data.session?.slot,0)
        restored.refresh(Calendar.current.date(byAdding:.day,value:1,to:s.today)!)
        XCTAssertNil(restored.data.session)
        XCTAssertTrue(restored.challengeDone.isEmpty)
        XCTAssertEqual(restored.xp,100)
    }
    func testEveryBudgetAndPriority() {
        for n in [15,30,45,60,90] {
            for goal in Goal.allCases {
                let p = Profile(goal:goal,minutes:n)
                XCTAssertTrue(p.valid)
                XCTAssertTrue(p.lengths.allSatisfy{$0>0})
                XCTAssertEqual(p.lengths.reduce(0,+),n)
                if let i = goal.slot { XCTAssertEqual(p.lengths[i],p.lengths.max()) }
                else { XCTAssertEqual(Set(p.lengths).count,1) }
            }
        }
    }
    func testSchedule() {
        var p = Profile(times:[500,505,700])
        XCTAssertFalse(p.valid)
        p.times = [500,800,700]
        XCTAssertTrue(p.valid)
        XCTAssertEqual(p.order,[0,2,1])
        p.times[2] = 1438
        XCTAssertFalse(p.valid)
    }
    func testRestoreAndRollover() {
        let key = UUID().uuidString
        let defaults = UserDefaults(suiteName:key)!
        defer { defaults.removePersistentDomain(forName:key) }
        let s = Store(defaults:defaults)
        s.data.draft.name = "Maya"
        s.data.page = 4
        let t = Store(defaults:defaults)
        XCTAssertEqual(t.data.page,4)
        XCTAssertEqual(t.profile.name,"Maya")
        t.commit(t.profile)
        t.timer(0)
        let restored = Store(defaults:defaults)
        XCTAssertNotNil(restored.data.session?.started)
        restored.timer(0)
        XCTAssertNil(restored.data.session?.started)
        for i in 0...2 {restored.toggle(i)}
        XCTAssertNil(restored.data.session)
        let id = restored.id
        restored.refresh(Calendar.current.date(byAdding:.day,value:1,to:restored.today)!)
        XCTAssertEqual(restored.done.count,0)
        XCTAssertEqual(restored.streak,1)
        restored.commit(Profile(minutes:60))
        XCTAssertEqual(restored.data.log[id]?.total,30)
        restored.refresh(Calendar.current.date(byAdding:.day,value:1,to:restored.today)!)
        XCTAssertEqual(restored.streak,0)
    }
    func testTasksAndJournalAreSavedByDate() {
        let key = UUID().uuidString
        let defaults = UserDefaults(suiteName:key)!
        defer {defaults.removePersistentDomain(forName:key)}
        let s = Store(defaults:defaults)
        let id = s.id
        s.updateTasks([Extra(title:"Pack",done:true)],for:id)
        s.save(Entry(mood:4,text:"Finished"),for:id)
        let restored = Store(defaults:defaults)
        XCTAssertTrue(restored.tasks(for:id).first!.done)
        XCTAssertEqual(restored.entry(for:id).text,"Finished")
        restored.refresh(Calendar.current.date(byAdding:.day,value:1,to:restored.today)!)
        XCTAssertTrue(restored.tasks(for:restored.id).isEmpty)
        XCTAssertNil(restored.entry(for:restored.id).mood)
        restored.save(Entry(),for:id)
        XCTAssertNil(restored.data.entries?[id])
    }
}

extension PlanTests {
    func testWorkoutLengthsAndNotebook() {
        for move in Move.allCases {
            for minutes in [3,5,10,15,25,30,45,90] {
                let steps = move.routine(seconds:minutes*60)
                XCTAssertEqual(steps.reduce(0){$0+$1.length},minutes*60)
                XCTAssertTrue(steps.allSatisfy{$0.length > 0 && !$0.cue.isEmpty})
            }
        }
        let suite = UUID().uuidString
        let d = UserDefaults(suiteName:suite)!
        defer {d.removePersistentDomain(forName:suite)}
        let store = Store(defaults:d)
        store.save(Entry(title:"Sunday"),for:store.id)
        XCTAssertEqual(Store(defaults:d).entry(for:store.id).title,"Sunday")
    }
}
