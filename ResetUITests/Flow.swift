import XCTest

final class Flow: XCTestCase {
    // During the iOS tab transition, both the departing and arriving views
    // can expose the label. Wait for the visible tab before trying to tap it.
    @MainActor
    private func openTab(_ name:String,in app:XCUIApplication) {
        let tab = app.tabBars.buttons.matching(identifier:name).firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout:5),name)
        XCTAssertTrue(tab.wait(for:\.isHittable,toEqual:true,timeout:4),name)
        tab.tap()
    }

    @MainActor
    func testSoundSelectionAndEditor() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-resetUITest","-testWakeSetup"]
        app.launch()
        func capture(_ name:String) {
            Thread.sleep(forTimeInterval:0.6)
            let shot = XCTAttachment(screenshot:app.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            add(shot)
        }
        XCTAssertTrue(app.buttons["Wake time"].waitForExistence(timeout:6))
        app.buttons["Wake time"].tap()
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout:4))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Bloom"].waitForExistence(timeout:6))
        XCTAssertTrue(app.buttons["Glass"].isHittable)
        app.buttons["Bloom"].tap()
        XCTAssertTrue(app.buttons["Bloom"].isSelected)
        XCTAssertTrue(app.buttons["Import audio"].isHittable)
        capture("11-Wake")
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.buttons["Strength training"].waitForExistence(timeout:4))
        app.launchArguments = ["-resetUITest"]
        app.launch()
        for name in ["Start a one-minute reset","My focus","Show my reset","I did it","Use the 15-minute plan"] {
            XCTAssertTrue(app.buttons[name].waitForExistence(timeout:5))
            app.buttons[name].tap()
        }
        XCTAssertTrue(app.buttons["upNext"].waitForExistence(timeout:4))
        openTab("Plan",in:app)
        XCTAssertTrue(app.buttons["Alarm & sounds"].waitForExistence(timeout:4))
        app.buttons["Alarm & sounds"].tap()
        XCTAssertTrue(app.buttons["Import audio"].waitForExistence(timeout:5))
        app.buttons["Drift"].tap()
        app.buttons["Save changes"].tap()
        XCTAssertTrue(app.buttons["Alarm & sounds"].waitForExistence(timeout:4))
        XCTAssertEqual(app.buttons["Alarm & sounds"].value as? String,"Drift")
        app.buttons["Edit routine"].tap()
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout:4))
        XCTAssertTrue(app.buttons["Save"].exists)
        capture("28-Edit")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Edit routine"].waitForExistence(timeout:4))
    }

    @MainActor
    func testCompactChallengesAndTimer() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-resetUITest"]
        app.launch()
        for name in ["Start a one-minute reset","My focus","Show my reset","I did it","Use the 15-minute plan"] {
            XCTAssertTrue(app.buttons[name].waitForExistence(timeout:5))
            app.buttons[name].tap()
        }
        app.buttons["Challenges & extra tasks"].tap()
        let challenge = app.buttons.matching(NSPredicate(format:"identifier BEGINSWITH %@","challenge-")).firstMatch
        XCTAssertTrue(challenge.waitForExistence(timeout:4))
        challenge.tap()
        app.buttons["Complete challenge"].tap()
        app.buttons["Done"].tap()
        openTab("Focus",in:app)
        app.buttons["Work"].tap()
        XCTAssertTrue(app.buttons["Work"].isSelected)
        app.buttons["Move"].tap()
        XCTAssertTrue(app.buttons["Move"].isSelected)
        app.buttons["Timer 25 minutes"].tap()
        XCTAssertTrue(app.staticTexts["25:00"].waitForExistence(timeout:3))
        app.buttons["Start timer"].tap()
        app.buttons["Pause"].tap()
        openTab("Progress",in:app)
        XCTAssertTrue(app.staticTexts["10 XP"].waitForExistence(timeout:3))
        XCTAssertTrue(app.buttons["Resume timer"].waitForExistence(timeout:4))
        let dock = XCTAttachment(screenshot:app.screenshot())
        dock.name = "TimerDock"
        dock.lifetime = .keepAlways
        add(dock)
        app.buttons["Resume timer"].tap()
        app.buttons["Pause timer"].tap()
        app.buttons["openTimer"].tap()
        XCTAssertTrue(app.buttons["Resume"].waitForExistence(timeout:3))
        app.buttons["Mark complete"].tap()
        openTab("Progress",in:app)
        XCTAssertTrue(app.staticTexts["30 XP"].waitForExistence(timeout:3))
        XCTAssertFalse(app.buttons["openTimer"].exists)
    }
    @MainActor
    func testTimeEstimate() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetUITest","-testTimeEstimate"]
        app.launch()
        XCTAssertTrue(app.staticTexts["That’s 14.0 hours each week."].waitForExistence(timeout:5))
        let shot = XCTAttachment(screenshot:app.screenshot())
        shot.name = "06-Scrolling"
        shot.lifetime = .keepAlways
        add(shot)
        app.sliders.firstMatch.adjust(toNormalizedSliderPosition:0.5)
        let slider = app.sliders.firstMatch
        let minutes = Double(slider.value as? String ?? "") ?? 0
        XCTAssertGreaterThan(minutes,120)
        let weekly = minutes / 60 * 7
        XCTAssertTrue(app.staticTexts["That’s \(weekly) hours each week."].waitForExistence(timeout:4))
    }
    @MainActor
    func testStarterPlan(){
        let app = XCUIApplication()
        app.launchArguments = ["-resetUITest"]
        app.launch()
        for name in ["Start a one-minute reset","My focus","Show my reset","I did it","Use the 15-minute plan"] {
            XCTAssertTrue(app.buttons[name].waitForExistence(timeout:4))
            app.buttons[name].tap()
        }
        app.buttons["Challenges & extra tasks"].tap()
        XCTAssertTrue(app.buttons["Close distracting tabs"].waitForExistence(timeout:4))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["session1"].label.contains("5 min"))
    }
    @MainActor
    func testCompleteReset() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-resetUITest"]
        app.launch()
        func tap(_ str:String) {
            if ["Today","Focus","Plan","Journal","Progress"].contains(str) {
                openTab(str,in:app)
                return
            }
            let b = app.buttons[str]
            XCTAssertTrue(b.waitForExistence(timeout:4),str)
            b.tap()
        }
        func shot(_ name:String) {
            Thread.sleep(forTimeInterval:0.55)
            let item = XCTAttachment(screenshot:app.screenshot())
            item.name = name
            item.lifetime = .keepAlways
            add(item)
        }
        func page(_ name:String,_ next:String = "Continue") {
            shot(name)
            tap(next)
        }
        page("01-Welcome","Start a one-minute reset")
        tap("My energy")
        shot("Sleepy")
        tap("My focus")
        shot("Determined")
        tap("My space")
        page("02-Problem","Show my reset")
        tap("Start one minute")
        page("03-Reset","I did it")
        page("04-Win","Personalize my routine")
        tap("Learn a skill")
        page("05-Goal")
        page("06-Scrolling")
        tap("60 minutes")
        page("07-Trade","See what fits")
        page("08-Week","Plan my day")
        tap("I go out and skip my plans")
        page("09-Barrier")
        page("10-Rule")
        tap("Bloom")
        XCTAssertTrue(app.buttons["Bloom"].isSelected)
        page("11-Wake")
        tap("Yoga")
        shot("Relaxed")
        tap("Strength training")
        tap("At the gym")
        page("12-Move")
        tap("Build my business")
        page("13-Project")
        tap("Make a checklist")
        page("14-First")
        tap("Tech")
        tap("Python")
        XCTAssertTrue(app.buttons["Python"].isSelected)
        tap("All")
        tap("Video editing")
        page("15-Skill")
        tap("Just starting")
        tap("Make a portfolio")
        page("16-Level","Build my first week")
        tap("Day 3")
        page("17-Practice")
        page("18-Budget","Set my schedule")
        page("19-Schedule")
        tap("What did I learn?")
        page("20-Prompt")
        page("21-Alerts","Not now")
        page("22-Projection","See my routine")
        XCTAssertTrue(app.buttons["Challenge a friend"].waitForExistence(timeout:4))
        page("23-Reveal","Start my reset")
        page("24-Today","session2")
        tap("Start timer")
        page("25-Focus","Pause")
        tap("Mark complete")
        tap("Today")
        tap("Complete Wake & move")
        tap("Complete Deep work")
        XCTAssertTrue(app.buttons["upNext"].label.contains("Day complete"))
        shot("30-Complete")
        tap("Progress")
        shot("26-Progress")
        tap("All-time totals & XP")
        XCTAssertTrue(app.staticTexts["How XP works"].waitForExistence(timeout:4))
        tap("Done")
        tap("Calendar")
        shot("31-Calendar")
        tap("Challenge")
        XCTAssertTrue(app.buttons["Challenge a friend"].waitForExistence(timeout:4))
        shot("32-Challenge")
        tap("Plan")
        let task = app.textFields["Add a task"]
        XCTAssertTrue(task.waitForExistence(timeout:3))
        task.tap()
        task.typeText("Pack gym bag\n")
        tap("Pack gym bag")
        app.swipeDown()
        page("27-Plan","Edit routine")
        page("28-Edit","Cancel")
        tap("Journal")
        shot("33-CheckIn")
        tap("Journal date")
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout:4))
        tap("Done")
        tap("Good")
        XCTAssertTrue(app.buttons["Good"].isSelected)
        tap("Great")
        XCTAssertTrue(app.buttons["Great"].isSelected)
        let journal = app.descendants(matching:.any)["reflection"].firstMatch
        XCTAssertTrue(journal.waitForExistence(timeout:3))
        journal.tap()
        journal.typeText("I cut my first short film.")
        tap("Done")
        page("29-Journal","Plan")
        app.swipeUp()
        tap("Preferences")
        tap("Revisit onboarding")
        tap("Return to my plan")
        tap("Today")
        XCTAssertTrue(app.buttons["upNext"].label.contains("Day complete"))
    }
}

// Integration check for a simulator seeded with Reset Sunrise.m4a in Files.
#if RESET_AUDIO_FIXTURE
extension Flow {
    @MainActor
    func testImportFromFiles() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-resetUITest"]
        app.launch()
        func shot(_ name:String) {
            Thread.sleep(forTimeInterval:0.7)
            let item = XCTAttachment(screenshot:app.screenshot())
            item.name = name
            item.lifetime = .keepAlways
            add(item)
        }
        func tap(_ name:String) {
            let button = app.buttons[name]
            XCTAssertTrue(button.waitForExistence(timeout:5),name)
            button.tap()
        }
        for name in ["Start a one-minute reset","My focus","Show my reset","I did it","Use the 15-minute plan"] { tap(name) }
        openTab("Plan",in:app)
        tap("Alarm & sounds")
        shot("34-Sounds")
        tap("Import audio")
        let match = app.descendants(matching:.any).matching(NSPredicate(format:"label BEGINSWITH 'Reset Sunrise'")).firstMatch
        if !match.waitForExistence(timeout:2) && app.buttons["Browse"].exists {app.buttons["Browse"].firstMatch.tap()}
        let location = app.descendants(matching:.any).matching(NSPredicate(format:"label == 'On My iPhone'")).firstMatch
        if !match.waitForExistence(timeout:1) && location.exists {location.tap()}
        XCTAssertTrue(match.waitForExistence(timeout:4))
        match.tap()
        if !app.buttons["Use sound"].waitForExistence(timeout:1) && app.buttons["Open"].exists {tap("Open")}
        XCTAssertTrue(app.buttons["Use sound"].waitForExistence(timeout:6))
        tap("One second later")
        app.sliders["Clip length"].adjust(toNormalizedSliderPosition:0.28)
        XCTAssertTrue(app.buttons["Preview clip"].wait(for:\.isEnabled,toEqual:true,timeout:5))
        tap("Preview clip")
        shot("37-Editor")
        tap("Stop preview")
        tap("Use sound")
        XCTAssertTrue(app.buttons["Reset Sunrise"].waitForExistence(timeout:5))
        XCTAssertTrue(app.buttons["Reset Sunrise"].isSelected)
        XCTAssertTrue(app.buttons["Reset Sunrise"].isHittable)
        shot("38-Choice")
        tap("Save changes")
        XCTAssertTrue(app.buttons["Alarm & sounds"].waitForExistence(timeout:4))
        XCTAssertEqual(app.buttons["Alarm & sounds"].value as? String,"Reset Sunrise")
        tap("Alarm & sounds")
        XCTAssertTrue(app.buttons["Reset Sunrise"].waitForExistence(timeout:5))
        XCTAssertTrue(app.buttons["Reset Sunrise"].isSelected)
        tap("Reset Sunrise")
        tap("Bloom")
        tap("Save changes")
        tap("Alarm & sounds")
        tap("Delete Reset Sunrise")
        tap("Delete sound")
        XCTAssertTrue(app.buttons["Reset Sunrise"].waitForNonExistence(timeout:4))
        XCTAssertTrue(app.buttons["Bloom"].isSelected)
    }
}
#endif

extension Flow {
    @MainActor
    func testNotebookAndGuidance() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-resetUITest"]
        app.launch()
        func snap(_ name:String) {
            Thread.sleep(forTimeInterval:0.6)
            let screenshot = XCTAttachment(screenshot:app.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
        for title in ["Start a one-minute reset","My focus","Show my reset","I did it","Use the 15-minute plan"] {
            XCTAssertTrue(app.buttons[title].waitForExistence(timeout:5))
            app.buttons[title].tap()
        }
        snap("Dashboard")
        app.buttons["Complete Wake & move"].tap()
        app.buttons["Complete Deep work"].tap()
        snap("TwoDone")
        let score = app.buttons["Daily reset, 67 percent"]
        XCTAssertTrue(score.waitForExistence(timeout:4))
        score.tap()
        XCTAssertTrue(app.staticTexts["Your daily 100%"].waitForExistence(timeout:4))
        app.buttons["Done"].tap()
        app.buttons["Complete Skill practice"].tap()
        XCTAssertTrue(app.buttons["Daily reset, 100 percent"].waitForExistence(timeout:4))
        snap("FullDay")
        app.buttons["Undo Wake & move"].tap()
        app.buttons["Undo Deep work"].tap()
        app.buttons["Undo Skill practice"].tap()
        let blocker = app.buttons["appBlocker"].firstMatch
        XCTAssertTrue(blocker.isHittable)
        blocker.tap()
        XCTAssertTrue(app.staticTexts["App blocker"].waitForExistence(timeout:5))
        snap("Blocker")
        app.buttons["Done"].tap()
        app.buttons["session0"].tap()
        XCTAssertTrue(app.staticTexts["Warm up"].waitForExistence(timeout:4))
        snap("Guide")
        app.buttons["Workout steps"].tap()
        XCTAssertTrue(app.staticTexts["Walk tall at a comfortable pace, looking ahead."].waitForExistence(timeout:3))
        openTab("Journal",in:app)
        app.textFields["Untitled"].tap()
        app.typeText("Sunday morning")
        app.buttons["Done"].tap()
        snap("Notebook")
        app.buttons["Previous day"].tap()
        app.buttons["All entries"].tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout:4))
        app.searchFields.firstMatch.tap()
        app.typeText("Sunday")
        XCTAssertTrue(app.staticTexts["Sunday morning"].exists || app.buttons.matching(NSPredicate(format:"label CONTAINS 'Sunday morning'")).firstMatch.exists)
    }
    @MainActor
    func testScrollLayouts() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-resetUITest"]
        app.launch()
        func capture(_ name:String) {
            Thread.sleep(forTimeInterval:0.6)
            let attachment = XCTAttachment(screenshot:app.screenshot())
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        for title in ["Start a one-minute reset","My focus","Show my reset","I did it","Use the 15-minute plan"] {
            XCTAssertTrue(app.buttons[title].waitForExistence(timeout:5))
            app.buttons[title].tap()
        }
        capture("Today")
        app.swipeUp()
        capture("TodayEnd")
        openTab("Plan",in:app)
        capture("Plan")
        app.swipeUp()
        capture("PlanEnd")
        openTab("Focus",in:app)
        app.buttons["Workout steps"].tap()
        app.swipeUp()
        capture("FocusEnd")
        openTab("Journal",in:app)
        capture("Journal")
        openTab("Progress",in:app)
        capture("Progress")
        app.swipeUp()
        capture("ProgressEnd")
    }
}
