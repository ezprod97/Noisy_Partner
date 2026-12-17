# Noisy Partner v2: History and SNR, implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give every finished session a signal-to-noise score, show it on the summary with a noise strip, and replace the History list with a month calendar, a 14-day SNR curve and the selected day's sessions.

**Architecture:** All maths lives in `NoisyPartnerKit` as pure functions over the existing `Session` value, computed when shown, with no storage change. The app layer adds SwiftUI views: a calendar grid, a Swift Charts curve, and an SNR card plus strip on `SummaryView`. Partner lines gain score bands.

**Tech Stack:** Swift 6, SwiftUI, Swift Charts, SwiftData (unchanged), Swift Testing, XcodeGen.

**Spec:** `docs/superpowers/specs/2026-12-17-history-snr-design.md`

## Global Constraints

- iOS 17+, Swift 6 strict concurrency. No new package dependencies; charts use Apple's `Charts` framework.
- The score:
  - Refocus cost is **30 s per pickup**.
  - Noise is capped at the session duration.
  - `S = round(100 × signal / duration)` and `N = 100 − S`.
  - **On target when S ≥ 80.**
  - **Sessions under 120 s get no score.**
  - Unfinished sessions (`endedAt == nil`) are never scored.
- Days and weeks:
  - A day's score is time-weighted (Σ signal ÷ Σ duration) over finished, scored sessions **that started on that local day** (`Calendar.current`).
  - Weeks start **Monday**.
  - The curve covers the **14 days ending today**.
- Colours: on target **#B9A7FF** (`Palette.lilac`), below target **#FF7A59** (`Palette.coral`). No red or green. Opaque cards are #1D2040.
- Copy:
  - Partner lines contain none of the banned words in `PartnerLinesTests`. That test covers every line through `PartnerLines.allLines`.
  - Score text is formatted `"87 / 13"`. The target label is `"80 / 20 target"`.
- Every pickup mark on the noise strip is at least **2.5 %** of the strip's width.
- Accessibility: every calendar day, the curve and the strip have VoiceOver labels.
- Run `xcodegen generate` before any `xcodebuild` after adding files.
- Test commands:
  - Kit: `swift test --package-path NoisyPartnerKit`.
  - App: `xcodebuild test -project NoisyPartner.xcodeproj -scheme NoisyPartner -destination 'id=139F8524-D045-40C1-BBDC-F7FF416F4150'`.

## Review Focus

1. **Daylight-saving days (23 h or 25 h).** Day bucketing must use `Calendar.startOfDay`, never `86400` arithmetic. A session on the DST morning lands on the right day. Test in Task 2.
2. **An ended session whose last pickup has no `returnedAt`** (killed, then recovered). In-hand time runs to `endedAt`, and noise never exceeds duration. Test in Task 1.
3. **No sessions at all.** History opens without crashing:
   - an empty curve with only the target line,
   - the calendar locked to the current month,
   - the week line in its empty form.
   Test in Task 2 (`MonthGrid` limits, empty week).
4. **A session spanning midnight** counts entirely on its start day, and only once. Test in Task 2.
5. **Many sessions (hundreds).** History scoring is computed once per open in a single pass, not per cell redraw. Check in Task 5 that scores are computed in `.task`/`onAppear` into `@State`, not in `body`.

---

### Task 1: SNR score for one session

**Files:**
- Create: `NoisyPartnerKit/Sources/NoisyPartnerKit/SNR.swift`
- Test: `NoisyPartnerKit/Tests/NoisyPartnerKitTests/SNRTests.swift`

**Interfaces:**
- Consumes: `Session` (`startedAt`, `endedAt`, `pickups[].at`, `pickups[].returnedAt`).
- Produces:
  - `public struct SNR: Equatable, Sendable`:
    - static constants `target = 80`, `minimumDuration: TimeInterval = 120`, `refocusCost: TimeInterval = 30`;
    - stored `duration`, `inHand`, `pickups: Int`;
    - computed `noise`, `signal: TimeInterval`, `signalPercent: Int`, `noisePercent: Int`, `onTarget: Bool`, `label: String` (`"87 / 13"`);
    - `public init?(_ session: Session)`, which returns nil when unfinished or under 120 s.
  - `public struct NoiseMark: Equatable, Sendable { public let start: Double; public let end: Double }`. Both are fractions 0…1 of the session.
  - `extension Session`:
    - `public func noiseMarks() -> [NoiseMark]`, where each mark is widened to at least 0.025 around its start and clamped to 0…1;
    - `public func longestStretch() -> (from: TimeInterval, to: TimeInterval)?`, offsets from `startedAt` of the longest untouched span, or nil when unfinished.

- [ ] **Step 1: Write the failing tests** in `SNRTests.swift`, using a `t0 = Date(timeIntervalSince1970: 1_800_000_000)` helper:
  - `ownerTestSession`:
    - duration 1160 s, pickups (164→188), (677→691), (1052→1072);
    - `#expect(snr.noise == 148)`, `#expect(snr.signalPercent == 87)`, `#expect(snr.label == "87 / 13")`, `#expect(snr.onTarget)`.
  - `noPickupsIsPerfect`: 600 s session with no pickups, so `signalPercent == 100` and `noisePercent == 0`.
  - `pickupNeverReturnedRunsToEnd`:
    - 600 s session, one pickup at 500 with `returnedAt == nil`, `endedAt` at 600 (built with `Session(..., endedAt:, pickups:)` directly, not `end(at:)`);
    - `inHand == 100`, `noise == 130`.
  - `noiseCappedAtDuration`: 130 s session with 4 pickups (20 s each) gives `noise == 130` and `signalPercent == 0`.
  - `exactlyEightyIsOnTarget`: 300 s session, one pickup of 30 s, noise 60, so `signalPercent == 80` and `onTarget`.
  - `underTwoMinutesHasNoScore`: a 119 s session gives `SNR(s) == nil`; a 120 s session doesn't.
  - `unfinishedHasNoScore`: `endedAt == nil` gives nil.
  - `marksAreWidenedAndClamped`:
    - owner session marks have start ≈ 0.1414;
    - each `end - start >= 0.025`;
    - a pickup at the last second gives `end == 1`.
  - `longestStretchOffsets`: owner session gives `(188, 677)`.
- [ ] **Step 2: Run** `swift test --package-path NoisyPartnerKit --filter SNRTests`. Expected: FAIL to compile, `SNR` not found.
- [ ] **Step 3: Implement** `SNR.swift`.
  - `inHand` sums `(min(returnedAt ?? end, end) − max(at, start))` clamped ≥ 0.
  - `signalPercent` = `Int((100 * signal / duration).rounded())`.
  - `longestStretch` reuses the span logic. Make `untouchedSpans` produce `(from, to)` pairs internally and keep `longestUntouched` and `currentUntouched` unchanged.
- [ ] **Step 4: Run** the kit suite. Expected: all pass (23 old + 9 new).
- [ ] **Step 5: Commit** `feat(kit): SNR score, noise marks and longest stretch`.

### Task 2: History aggregation and month grid

**Files:**
- Create: `NoisyPartnerKit/Sources/NoisyPartnerKit/SNRHistory.swift`
- Test: `NoisyPartnerKit/Tests/NoisyPartnerKitTests/SNRHistoryTests.swift`

**Interfaces:**
- Consumes: `SNR`, `Session`.
- Produces:
  - `public struct DayScore: Equatable, Sendable { public let day: Date /* startOfDay */; public let signalPercent: Int; public var onTarget: Bool }`
  - `public struct WeekSummary: Equatable, Sendable { public let signalPercent: Int?; public let daysOnTarget: Int; public let daysScored: Int }`
  - `public enum SNRHistory`:
    - `static func dayScores(_ sessions: [Session], calendar: Calendar) -> [Date: DayScore]`
    - `static func week(_ sessions: [Session], today: Date, calendar: Calendar) -> WeekSummary`, covering Monday of today's week through today.
    - `static func curve(_ sessions: [Session], today: Date, days: Int = 14, calendar: Calendar) -> [(day: Date, percent: Int?)]`, oldest first, with exactly `days` entries.
    - `static func sessions(on day: Date, in sessions: [Session], calendar: Calendar) -> [Session]`, newest first, unfinished excluded.
  - `public struct MonthGrid: Sendable`:
    - `init(month: Date, calendar: Calendar)`;
    - `let monthStart: Date`;
    - `let cells: [Date?]`, Monday-first, leading nils, padded with trailing nils to a multiple of 7;
    - `func canGoBack(earliest: Date?) -> Bool`, false when `earliest` is nil or in this month or later;
    - `func canGoForward(today: Date) -> Bool`, false when this is today's month;
    - `func shifted(by months: Int) -> MonthGrid`.

- [ ] **Step 1: Write the failing tests.** Use a fixed `Calendar(identifier: .gregorian)` with `timeZone = TimeZone(identifier: "America/Chicago")!`. Build dates with `DateComponents`.
  - `dayScoreIsTimeWeighted`:
    - same day: 2400 s with signalPercent 90 (noise 240), and 300 s with noise 150;
    - expected day percent = round(100 × (2160+150)/2700) = 86.
  - `shortAndUnfinishedSessionsIgnored`: one 60 s session and one unfinished session give no entry for that day.
  - `midnightSessionCountsOnStartDay`:
    - 23:50 → 00:30 session;
    - an entry for the start day only, `dayScores.count == 1`.
  - `dstDayBucketsCorrectly`:
    - session at 2026-03-08 09:00 local (DST start in Chicago);
    - key == `calendar.startOfDay(for:)` that date;
    - `curve` with today = 2026-03-09 has its 2026-03-08 entry non-nil.
  - `weekStartsMonday`:
    - today = Thu 2026-12-17; sessions Sun 13 (outside), Mon 14 (82), Wed 16 (70);
    - `daysScored == 2`, `daysOnTarget == 1`.
  - `emptyWeek`: no sessions gives `WeekSummary(signalPercent: nil, daysOnTarget: 0, daysScored: 0)`.
  - `curveHasFourteenDaysWithGaps`:
    - `count == 14`;
    - last day == startOfDay(today);
    - days without sessions are `nil`.
  - `decemberGrid`:
    - `MonthGrid(month: 2026-12-10)`;
    - `cells.first == nil`, `cells[1]` is Dec 1 (a Tuesday);
    - `cells.compactMap{$0}.count == 31`, `cells.count % 7 == 0`.
  - `gridLimits`:
    - December 2026 with today 2026-12-17 gives `canGoForward == false`;
    - `canGoBack(earliest: nil) == false`;
    - `canGoBack(earliest: 2026-11-03) == true`;
    - `shifted(by: -1).canGoBack(earliest: 2026-11-03) == false`.
- [ ] **Step 2: Run** `swift test --package-path NoisyPartnerKit --filter SNRHistoryTests`. Expected: FAIL to compile.
- [ ] **Step 3: Implement** `SNRHistory.swift`.
  - Bucket by `calendar.startOfDay(for: session.startedAt)`.
  - Step days with `calendar.date(byAdding: .day, ...)`, never seconds.
  - Monday is `calendar.dateInterval(of: .weekOfYear)` on a copy with `firstWeekday = 2`.
  - Week percent is time-weighted over the week's scored sessions.
- [ ] **Step 4: Run** the kit suite. Expected: all pass.
- [ ] **Step 5: Commit** `feat(kit): day, week and 14-day SNR history, month grid`.

### Task 3: Partner lines by score, and stable history seeds

**Files:**
- Modify: `NoisyPartnerKit/Sources/NoisyPartnerKit/PartnerLines.swift`
- Test: `NoisyPartnerKit/Tests/NoisyPartnerKitTests/PartnerLinesTests.swift`

**Interfaces:**
- Produces:
  - `Situation.sessionScored(signalPercent: Int)`
  - `public static func snrLines(signalPercent: Int) -> [String]`, with three bands: ≥ 80, 70–79, < 70.
  - `public static func seed(for id: UUID) -> UInt64`, the first 8 bytes of the UUID.
  - `expression(for: .sessionScored)`: `.proud` when ≥ 80, `.content` for 70–79, `.annoyed` below 70.
  - `allLines` includes all three bands.

- [ ] **Step 1: Write the failing tests.**
  - `scoredLinesByBand`:
    - `snrLines(signalPercent: 87)` contains `"Clean signal. Above the line."`;
    - `snrLines(signalPercent: 75)` contains `"Close. A little static."`;
    - `snrLines(signalPercent: 50)` contains `"Noisy one. Happens. Next round's yours."`;
    - each band has ≥ 3 lines;
    - bands don't share lines.
  - `scoredLineComesFromBand`: `PartnerLines(seed: 1).line(for: .sessionScored(signalPercent: 80))` is in `snrLines(signalPercent: 80)`.
  - `seedIsStablePerSession`: the same UUID gives an equal seed; two different fixed UUIDs give different seeds.
  - The existing banned-words test then also covers the new lines, with no edit needed.
- [ ] **Step 2: Run** the kit suite filtered to `PartnerLinesTests`. Expected: FAIL to compile.
- [ ] **Step 3: Implement.** Write the remaining lines in the partner's voice, playful and never scolding (spec "Partner lines").
- [ ] **Step 4: Run** the kit suite. Expected: all pass.
- [ ] **Step 5: Commit** `feat(kit): partner lines by SNR band, stable per-session seed`.

### Task 4: Summary SNR card and noise strip

**Files:**
- Create: `NoisyPartner/UI/SNRCard.swift` (holds `SNRCard` and `NoiseStrip`)
- Modify: `NoisyPartner/UI/SummaryView.swift`, which gains `let session: Session`
- Modify: `NoisyPartner/UI/RootView.swift` and `NoisyPartner/UI/HistoryView.swift` (callers pass the session)
- Modify: `NoisyPartner/Session/SessionController.swift` (`end()` headline)
- Modify: `NoisyPartner/UI/Theme.swift`, adding `Palette.lilac` and `Palette.coral` if missing
- Test: `NoisyPartnerTests/SessionControllerTests.swift`

**Interfaces:**
- Consumes: `SNR`, `NoiseMark`, `Session.noiseMarks()`, `Session.longestStretch()`, `Situation.sessionScored`, `PartnerLines.snrLines`.
- Produces:
  - `SummaryView(summary:session:headline:closing:doneTitle:onDone:)`;
  - `SNRCard(snr: SNR)`;
  - `NoiseStrip(session: Session)`.

- [ ] **Step 1: Write the failing test** `endHeadlineUsesScore`:
  - use the ClockHarness;
  - start at base;
  - push face down 0–300 s, lift −0.3 for 300–330, face down 330–600;
  - set the clock to base+600 and call `end()`;
  - `#expect(PartnerLines.snrLines(signalPercent: SNR(c.session!)!.signalPercent).contains(c.partnerLine))`.
  - Also `endHeadlineFallsBackWhenTooShort`: a 60 s session's headline is not in any SNR band.
- [ ] **Step 2: Run** the app tests. Expected: the new tests FAIL.
- [ ] **Step 3: Implement.**
  - In `end()`, `say(.sessionScored(signalPercent:))` when `SNR(session)` is non-nil, else keep `.sessionEnd`.
  - `SNRCard` follows mockup 6:
    - Fredoka 52 `S` in lilac, `/ N` 34 in muted and coral;
    - a 14 pt bar split by %, with a white 2 pt tick at 80 %;
    - the maths line `"Noise = {inHand} in your hand + 30 s refocus for each of {n} pickups = {noise}"`, singular "pickup" when n == 1.
  - `NoiseStrip` is a 34 pt rounded bar with lilac at 35 % opacity and coral rectangles at the marks. Below it:
    - labels `0`, the first pickup's `m:ss`, and the end `m:ss`;
    - `"Longest clean stretch: X min, from a to b"`.
    - Accessibility label: `"Session timeline: pickups at …"`.
  - In `SummaryView`, insert the card and strip under the headline. Show `"Too short to score"` when `SNR(session) == nil`. Keep the existing breakdown cards below, in a `ScrollView` if needed.
- [ ] **Step 4: Run** `xcodegen generate` then the app tests. Expected: all pass.
- [ ] **Step 5: Visual check.** Run with the `-demo summary` launch argument on the simulator (as in v1) and take a screenshot. Compare it with mockup 6. Fix clear layout faults once.
- [ ] **Step 6: Commit** `feat: SNR card and noise strip on the session summary`.

### Task 5: History screen with calendar and curve

**Files:**
- Create: `NoisyPartner/UI/History/MonthCalendarView.swift`, `NoisyPartner/UI/History/SNRCurveView.swift`, `NoisyPartner/UI/History/DaySessionsView.swift`
- Modify: `NoisyPartner/UI/HistoryView.swift`, rewritten as the new screen
- Modify: `NoisyPartner/UI/SettingsView.swift`, which also gets `SceneBackground(phase: .idle)` behind it (the spec fixes the missing background on History and Settings)
- Modify: `NoisyPartner/App/NoisyPartnerApp.swift`, adding a DEBUG `-demo history` that seeds 14 days of sample sessions into the store
- Test: `NoisyPartnerTests/HistoryViewModelTests.swift`

**Interfaces:**
- Consumes: everything from Task 2, `SNR`, `PartnerLines.seed(for:)`, `SummaryView` (Task 4), `SceneBackground`.
- Produces: `@MainActor @Observable final class HistoryModel`:
  - `init(sessions: [Session], today: Date, calendar: Calendar)`;
  - properties `grid: MonthGrid`, `selectedDay: Date`, `dayScores`, `curve`, `week: WeekSummary`;
  - methods `select(_ day: Date)`, which ignores future days, and `previousMonth()` / `nextMonth()`, which respect the grid limits;
  - `var weekLine: String`.

- [ ] **Step 1: Write the failing tests** in `HistoryViewModelTests`:
  - `startsOnTodayAndCurrentMonth`;
  - `cannotSelectFutureDay`, where `select(tomorrow)` leaves `selectedDay` unchanged;
  - `monthNavigationRespectsLimits`: with no sessions, `previousMonth()` keeps the grid unchanged;
  - `weekLineText`:
    - 4 on-target days gives `"This week: SNR 86 / 14, above target all 4 days."` (use sessions that give 86);
    - 2 of 3 gives `"…, above target 2 of 3 days."`;
    - none gives a line from the empty form, for example `"No sessions this week yet. I'm ready when you are."`.
- [ ] **Step 2: Run** the app tests. Expected: FAIL to compile.
- [ ] **Step 3: Implement `HistoryModel`**. Compute scores once in `init`, in a single pass over the sessions.
- [ ] **Step 4: Implement the views** following mockup 5.
  - `MonthCalendarView`:
    - a 7-column grid with `M T W T F S S` headers;
    - 38 pt cells, where today gets the `#2E3160` fill and future days are muted and disabled;
    - a 6 pt dot in lilac or coral;
    - each cell is a `Button` with label `"17 December, SNR 87, on target"` (or `"no session"`);
    - ‹ › buttons at 44 pt that are disabled at the limits;
    - the key row underneath.
  - `SNRCurveView`:
    - Swift Charts `LineMark` per contiguous run, so the line breaks over gaps (`series:` keyed by run index);
    - a `PointMark` coloured by on target;
    - a `RuleMark(y: 80)`, dashed, annotated `"80 / 20 target"`;
    - y domain `min(40, floor(lowest/10)*10)...100`;
    - `.accessibilityChartDescriptor` or a summary label.
  - `DaySessionsView`:
    - a weekday-and-date caption, then rows of mode · length, pickups · longest, and the score in band colour;
    - tapping a row opens `SummaryView` in a sheet, with its headline from `PartnerLines(seed: PartnerLines.seed(for: s.id))`;
    - the empty day uses the partner-voice line.
  - `HistoryView` puts `SceneBackground(phase: .idle)` behind a `ScrollView`, with opaque cards. It has the title "History", the week line, the calendar, the curve and the day list. It loads with `.task { model = HistoryModel(sessions: (try? store.all()) ?? [], today: .now, calendar: .current) }`.
- [ ] **Step 5: Run** `xcodegen generate`, then the app tests and the kit tests. Expected: all pass.
- [ ] **Step 6: Visual check.** Launch on the simulator with `-demo history`, take a screenshot, compare with mockup 5 and fix clear faults once. Also check an empty store.
- [ ] **Step 7: Commit** `feat: History screen with calendar, SNR curve and day sessions`.

### Task 6: On the owner's iPhone (owner action)

- [ ] Build and install with the same command as v1, using team `8497B8R53U` and bundle id `app.noisypartner.NoisyPartner.8497B8R53U`.
- [ ] The owner opens History and checks:
  - 17 Dec shows 87 / 13 with a lilac dot;
  - the curve shows their real days.
- [ ] The owner runs a session of 5 minutes or more with one pickup. The summary shows a score, the strip, and a headline from the right band.
- [ ] Record the result in the ledger.
