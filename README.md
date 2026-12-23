# Reset

Run the Reset scheme in Xcode on an iPhone simulator with iOS 17 or later. For a real iPhone, choose a signing team and a unique bundle identifier. The project includes the generated Xcode project and an XcodeGen spec.

## Setup

Every screen, from onboarding to the five main tabs, uses daytime landscapes on one white background, with rounded, borderless glass buttons. Tor, a battery on its side with a face, stands in the middle of Today and Focus. The charge fills from left to right and is the day’s number, so there is no second bar. One main color (violet) marks actions and selections, with pink and green in support. Reduce Motion stills Tor and the scene transitions.

Design references: [Brainrot](https://apps.apple.com/us/app/brainrot-screen-time-control/id6744338972) for putting one character and one number at the center, [Rift's onboarding sequence](https://screensdesign.com/apps/rift-secret-flights/) and [QUITTR's onboarding walkthrough](https://shotik.app/teardowns/quittr). Tor, the scenes and the copy are Reset's own. Conversion performance has not been measured; projections are based on the user's inputs, not promised outcomes.

## Tor's number

`Reset/Charge.swift` holds the rules. Hours of scrolling and how it leaves you set a starting number from 15 to 60. Each day begins there. Sessions, chores, challenges, extra tasks and a journal entry add points, and 75 points fill the bar to 100. A day offers more than 75, so one miss never rules out a full bar. The number comes from what you check off. It does not read Screen Time.

Tap **Start a one-minute reset** and choose a problem. The first task has an optional timer. Finishing it adds a checked task to Today. Skip bypasses the task. On first launch choose a 15-minute plan immediately or continue through all 30 pages, with one question on each. Setup saves as you go on first launch. To go through the entire flow again with a saved routine, open **Plan → Preferences → Revisit onboarding**. The close button returns to the current plan. Any one-minute action marked done is saved immediately. The final save applies changes. Existing users can also launch with the argument `-showResetSetup` for a one-time preview.

The detailed route includes a custom obstacle rule, an editable daily split, and seven practice exercises. The 40 built-in skills have individual seven-day plans. Search across all skills, browse five categories, or enter a custom skill. Other topics use a general practice template. After seven days the sequence repeats. Your goal sets the time split. The priority gets about half of your minutes, or you can split the time evenly with Build consistency. The scrolling estimate and daily target give a weekly projection. The six-month chart assumes daily completion for the next six calendar months. Editing the time budget changes that forecast.

## Daily use

- **Today** shows Tor, the day’s number, and one button for the next session. Below are the three sessions and your chores. Tap a session to open its timer, or check it off directly. Tap Tor for a hop. Challenges & extra tasks opens optional activities.
- **Plan** shows the routine, Edit routine, alarm settings, and tasks for today or tomorrow. Practice exercises and Preferences (reminders, Revisit onboarding) are folded away below. Changing an activity or its duration clears that checkmark for today and stops the active timer.
- **Focus** guides movement through a timed warm-up, rounds and a cooldown. Expand Workout steps to see the full sequence. The countdown sits under Tor with a flat progress bar. Starting folds the length buttons into the main one, and a reset button splits off beside Pause. The app blocker is here too. Choose 5, 15, 25 minutes or your planned length. Paused sessions preserve their chosen duration across launches. Only one timer runs at once.
- **Journal** saves titles, moods and notes by date. Turn pages with the arrows or open the books icon to search by title, date or text. Choose a past date to read or edit an entry.
- **Progress** separates Week, Calendar and Challenge. Week shows Tor’s number for each of the last seven days, your level and three totals. Each checked routine session earns 20 XP, a full day adds 20, a daily challenge earns 10, and a written journal entry earns 10 per day. Undoing a completion removes its points. Every 200 XP adds a level. Plan minutes reflect scheduled durations, even when a shorter timer is used. Extra tasks do not earn XP.

## Personal sounds

Open **Plan → Alarm & sounds** or use the wake-time screen in onboarding. Choose **Import audio** and pick a file from Files. Unprotected WAV, M4A, MP3 and AIFF files are good starting points. A voice memo can be saved to Files first. The editor lets you name the sound, choose a start and length, and preview the exact clip. **Use sound** adds it to your local library and selects it.

Turn on **Daily alarm** for a repeating wake alarm. Its time is the start of your movement session. Tap **Save changes** in Plan or finish onboarding to apply the selection. AlarmKit requires iOS 26 or later and alarm permission. On older versions, the sound works for local notifications. Enabled reminders and timer alerts use the same choice. The notifications permission is separate from the alarm permission.

Tap any sound to select and preview it, then tap again to stop. Choose **System default** to go back to the iPhone sound. Imported clips stay in the library when you change your selection. To remove a sound in use, save another choice first. Deleting a clip never deletes the original file.

Reset uses a security-scoped Files URL while the editor is open. The app reads only the selected audio range and stores a 16-bit mono PCM WAV in its own Library/Sounds directory. A 29-second cap keeps each sound below the [notification sound duration limit](https://developer.apple.com/documentation/usernotifications/unnotificationsound). The same filename is used for [AlarmKit](https://developer.apple.com/videos/play/wwdc2025/230/). Audio stays on the device and the app does not upload it to a server.

## Challenges and testing

The seven-day challenge starts with your first plan and repeats every week. Each day counts when all three sessions are complete. The share sheet sends a static image only if you choose a destination. It includes your goal, daily minutes and completion dots. Friends track their own weeks independently.

Reset does not read Screen Time, block apps or require a subscription or login. The routine rolls over at local midnight. Reminder delivery, sound playback and haptics need device verification. The app prepares audio off the main thread so the controls stay responsive.

Use Product → Test to run the unit and interface tests. The onboarding test uses isolated local storage. AudioImportTests checks trimming, conversion, persistence, rejection of invalid or silent files, fallback, and safe removal. To include the optional Files integration test on a simulator, place a disposable 36-second audio file called Reset Sunrise.m4a in On My iPhone. Run the tests with the additional Swift compilation condition RESET_AUDIO_FIXTURE. The test uses a dedicated test profile and removes its imported copy.

The tests cover all eight landscape assets, font registration, the clock and sound pickers, routine editing, the full onboarding flow, all five tabs, progress views, mood selection, challenge completion and the 25-minute timer. UI tests use separate local data. Conversion performance and physical-device behavior need separate testing.

## Liquid Glass

Glass is for controls. Lists, cards and other content stay flat. The helpers are in `Reset/Art.swift`: `resetGlass` and `soft` draw a rounded glass button, `GlassGroup` puts neighbors on one layer, `morph` names a piece so it can flow into another, and `morphSource` with `morphSheet` grow a sheet out of the button that opened it. From iOS 26 sheets, bars and the tab bar use the system’s glass, and the tab bar folds while you scroll down. iOS 17 and 18 use material and plain fades. The system settings for transparency and motion apply to all of it.

## Automatic builds

`.github/workflows/ios.yml` builds the app on GitHub’s Mac runners and runs the unit and interface tests on iOS 27 and iOS 26. Open a finished run under Actions to download its screenshots.

## Typography

The app ships one variable typeface, Bricolage Grotesque. ExtraBold sets the landscape titles and timer. The same family supplies body text, actions, segmented choices and tab labels. System pickers, alerts and SF Symbols use iOS rendering. The font and SIL Open Font License are bundled locally. Xcode excludes the older typefaces from the target.

## Artwork

Run `xcrun swift Design/Scenery.swift` in this directory to regenerate the icon and landscapes on macOS. Each of the eight scenes has a bright and a night image, 1500 × 1050, stored as light and dark appearances of one asset. The app is locked to light, so only the bright set shows. Its skies are white, the same as the page. The app uses the checked-in artwork directly. Each image has a flat sky at the top crop and a lower edge that matches the page. Keep the sky values in `Reset/Identity.swift` in sync with the palettes in the generator. `Color.pair` in `Reset/Art.swift` holds the two color sets. Tor is drawn in code in `Reset/Tor.swift`.

## Preview

Open `../Reset-preview.html` to browse the simulator captures offline. Choose a landscape, press the arrow keys or swipe. Select a landscape again to cycle through its other screens. The Alarm sounds shortcut opens six playable previews and a local file trimmer. Select a file, adjust the range and choose Save WAV to download your clip. Import that file on your phone to use it as an alarm. The phone images show sample data from the UI test.

To refresh the preview, run `testCompleteReset` on an iPhone simulator. With Xcode selected, run `python3 Design/Preview.py /path/to/Test.xcresult` in this directory. It reads the test attachments and embeds the screenshots, illustrations, typeface and sounds in one HTML file. A result bundle that also contains testImportFromFiles adds three more views of importing a custom sound.

## Live timer

Select a Focus duration and start the timer. Switch tabs to pause, resume or reopen the session from the mini player. The native tab accessory requires iOS 26.1 or later. Earlier releases use a safe-area control. Glass controls use material on iOS 17 and 18.

For device builds select the same signing team for Reset and TimerWidget. With Live Activities enabled, test the Lock Screen countdown and the expanded Dynamic Island controls on a supported iPhone. Tapping the activity opens Focus. When suspended at zero the activity becomes stale. Reset dismisses it when next active. Completing or resetting a session removes its activity. Timer notifications still depend on the daily reminders setting.

## Screen Time

The Reset app target uses Config/Reset.entitlements for Family Controls. Use a provisioning profile with Family Controls on a physical iPhone. From Today or Focus open App blocker, allow individual Screen Time access, select distractions and start blocking. Check that a chosen app is shielded, return to Reset and tap Stop blocking, then confirm access is restored. The selection is stored locally. Blocking is manual and independent of the session timer. The account holder needs Apple’s Family Controls distribution approval before release.

## Onboarding planning

Open [the onboarding map](Design/Onboarding-map.html) in a browser to review all 30 pages, reorder the proposed flow, write notes and mark screens for revision. Notes are saved in that browser. Export the JSON plan to share it or keep a backup. The board is a planning tool and does not modify the SwiftUI flow.
