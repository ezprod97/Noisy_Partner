# Noisy Partner v2: History and signal-to-noise (SNR)

Status: approved by the owner (mockups 5 and 6 on the design canvas, 2026-12-17).
Builds on v1 (`2026-12-16-noisy-partner-design.md`), merged on `main`.

## Why

The owner wants to see their concentration over time. Saving it matters most, and it should come with a curve that shows whether they are improving. The measure is called **SNR, signal-to-noise ratio**, after the "80/20 signal" idea about focused work: most of your time should be signal, and noise should stay under about 20%. The partner already calls the phone noise, so the name fits the app.

## Goals

- A **History screen** with a month calendar, a **14-day SNR curve** with an **80 / 20 target line**, and the selected day's sessions.
- An **SNR score** on every session summary, with a strip showing where the noise happened.
- All of it is built from the data v1 already saves. Past sessions get scores too.

## Non-goals

- No accounts, login, server or sync. The owner dropped these. History moves to a new phone through the normal iPhone backup (iCloud or computer).
- No sharing or export. No weekly or monthly curves. No Screen Time.
- No change to how sessions are detected or saved.

## Anti-goals

- **No shaming.** A below-target day is coral, not red, and the copy stays playful (v1 tone rule: the partner never scolds).
- **The score must be explainable in one line.** If people can't see why they got 87, the score has failed.

## Approaches considered

1. **Chosen: Swift Charts + a custom calendar grid, with the score maths in `NoisyPartnerKit`.** Swift Charts is Apple's built-in library: no new dependency, works with VoiceOver and dark mode. The score is computed when shown, so nothing about storage changes and the formula can be tuned later.
2. Third-party chart library: dropped, because it's an extra dependency for nothing Swift Charts lacks.
3. Saving the score with each session: dropped, because it needs a storage migration and saved scores go stale if the formula changes.
4. Web dashboard: dropped, because it needs a server, which the owner ruled out.

## The score

For one finished session:

- `duration` = end − start (as v1 `Session.duration`).
- `inHand` = for each pickup, the time from `at` to `returnedAt`, or to the session end if the phone never went back down. Clamped to the session.
- `noise` = `inHand` + **30 s × number of pickups** (the refocus cost), capped at `duration`.
- `signal` = `duration` − `noise`.
- **SNR shown as `S / N`**, where `S` = round(100 × signal / duration) and `N` = 100 − `S`. Example: the owner's 17 Dec test session, 19 min 20 s with 3 pickups and 58 s in hand, gives noise 2 min 28 s and **87 / 13**.
- **Target: `S` ≥ 80.** A score of exactly 80 counts as on target.
- *(builder's call, noted)* A session shorter than **2 minutes** has no score. It still appears in the day's list without one, and does not count toward the day.
- Skipped answers don't matter: SNR uses only times.

**A day's score** is time-weighted across the finished sessions that *started* on that local calendar day: total signal ÷ total duration. A short bad session doesn't outweigh a long good one.

**The week line** covers Monday to today. It shows the week's time-weighted SNR and how many days with sessions were on target, for example "This week: SNR 86 / 14, above target all 4 days". With no sessions this week, it says so in the partner's voice.

Unfinished sessions (still running, or recovered and not ended) are left out of every score.

## Screens

### History (mockup 5)

It opens from the Start screen where v1's History button is, and replaces v1's plain list.

1. **Title "History"**, with the week line under it.
2. **Month calendar**, weeks starting Monday.
   - **‹ / ›** move between months. You can't go past the current month, and you can't go back before the month of the first saved session.
   - Each day with a score gets a dot: **lilac #B9A7FF** for on target, **coral #FF7A59** for below. No session means no dot. These two colours differ in lightness, so the dots work for colour-blind people.
   - Today has a filled rounded background. Future days are dimmed and can't be tapped.
   - A small key under the grid: "80 / 20 or better", "Below target".
3. **"Signal, last 14 days" curve**, the 14 days ending today, built with Swift Charts.
   - Each day with a score is a point: lilac if on target, coral if below. The line breaks over days with no sessions; it is never drawn through them.
   - A dashed **80 / 20 target** line with its label.
   - The y axis runs from 40, or lower when a day is lower (rounded down to a multiple of 10), up to 100.
4. **The selected day's sessions.** Today is selected at first; tapping a calendar day changes it. Each row shows mode, length, pickups, longest stretch and the score.
   - Tapping a row opens that session's summary.
   - A day with no sessions shows a one-line empty state in the partner's voice.

### Session summary (mockup 6)

This applies both at the end of a session and when a summary is opened from History.

1. Partner face, mode · length · date, and a headline.
2. **SNR card:** the big `S / N`, a bar split lilac/coral with a white tick at 80%, and the maths in one line, for example "Noise = 58 s in your hand + 30 s refocus for each of 3 pickups = 2 min 28 s".
3. **"Where the noise was":** the session as a horizontal strip with a coral mark at each pickup. The marks are drawn at least 2.5% wide so short pickups stay visible. Below it: start time, first pickup time, end time, and "Longest clean stretch: X min, from a to b".
4. Pickups and main reason as tiles. The v1 mood and reason breakdown cards stay below them and scroll. The partner's line, then **History** and **New session** buttons.
5. With no score (under 2 minutes), the SNR card and strip are replaced by one line: "Too short to score".

### Partner lines

These are new lines for the summary headline, chosen by score. They go in `PartnerLines` and are covered by the existing test that rejects shaming words.
- **On target**, for example: "Clean signal. Above the line."
- **Just below (70–79)**, for example: "Close. A little static."
- **Low (under 70)**, for example: "Noisy one. Happens. Next round's yours."

Several lines per band, picked with the existing seeded generator.

## Look

- Same as v1: ground #15172B, cards #1D2040, Fredoka headings, Inter body.
- The animated background shows behind History too, at the v1 strength (45%). This also fixes the v1 minor issue that History and Settings had none.
- Cards are opaque, so the charts stay readable over the background.
- VoiceOver:
  - each calendar day reads like "17 December, SNR 87, on target",
  - the curve has an audio graph or a summary label,
  - the noise strip reads its pickup times.

## Also fixed while here

- v1 minor #8: History headlines changed on every launch. Seed each session's line from its id so it stays the same.

## What's left to the builder

- File layout, view names, and whether the score is a new type or an extension of `SessionSummary`.
- Exact calendar cell sizes and spacing, matching mockup 5.
- How the y-axis minimum is drawn in Swift Charts.

## Done means

- Unit tests for the score in `NoisyPartnerKit` cover:
  - the 17 Dec example (87 / 13),
  - no pickups (100 / 0),
  - a pickup that never returns,
  - the noise cap at the session length,
  - exactly 80,
  - under 2 minutes,
  - a day's time weighting,
  - sessions across midnight (counted on their start day),
  - the week line.
- App tests for calendar month limits and day selection.
- Checked on the owner's iPhone with their real sessions: History, the curve, and the summary for a new session.

## Addendum (owner-approved 2026-12-17): after-session note

- On the summary, under the score: **"How do you feel now?"** with the five pickup mood emojis and a one-line text box ("A few words…", max **140** characters). Both are optional. Text is trimmed, and blank text means no note.
- It saves as you type (no button), with the session: two new optional fields, so existing sessions still load. It doesn't affect the score.
- After a mood or note is set, the partner replies with one short line under the card (for example "Noted. Proud of us."). The no-shaming rule applies.
- History rows show the emoji and note under the session. A summary opened from History can add or edit the note.
