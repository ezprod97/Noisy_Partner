# Noisy Partner — Design

Date: 2026-12-16
Status: draft, awaiting approval

## Intent

Noisy Partner is an iPhone app that helps you be more present with people and focus better by making every phone pickup *felt in the moment*. A partner character lives in the app: when you lift your phone during a session it reacts immediately (sulks, gets annoyed, teases), asks why you picked it up and how you feel, and cheers up when you put the phone back down.

Why: screen-time apps report usage after the fact, and nobody changes behaviour from a weekly chart. Immediate, playful, personal feedback, plus learning *why* and *in what mood* you reach for the phone, is what changes the habit.

Reference: **Nod** (iOS), which starts a focus session when the phone is laid face down and counts each pickup live. Noisy Partner borrows the face-down mechanic and adds the character, reasons, moods and sound.

## Goals

- Count every pickup during a session, exactly and live.
- React instantly with a character that has a playful-but-honest personality.
- Capture, per pickup, a mood emoji and a reason in one tap each.
- Show at session end how it went: pickups, moods, reasons, longest streak without touching the phone.

## Non-goals (v1)

- All-day tracking outside sessions.
- Daily reaction to Screen Time totals: planned for **v2** (needs Apple's Family Controls entitlement, which requires an approval request). *(My call: you picked approach A; I've assumed this deferral, which I proposed alongside it. Say if you want it in v1.)*
- Blocking or locking other apps.
- Android, accounts, cloud sync, social features.

## Anti-goals (a failure even if it works)

- The partner shames, guilt-trips or lectures. It may sulk and tease; it never moralises.
- Answering the pickup prompt feels like a chore, so people stop answering or quit.
- It embarrasses you in public (sound in a cinema or on a date).
- Generic "motivational poster" quotes.

## Constraints

- iOS does not tell third-party apps about unlocks or pickups. Pickups can only be detected while Noisy Partner is the foreground app.
- Detection therefore relies on: app in foreground, proximity monitoring on (screen goes dark face down), Core Motion detecting the flip / lift.
- **Unverified:** that the app keeps receiving motion updates while proximity has turned the screen off, and that iOS doesn't lock the device during a long face-down session. This is inferred from how Nod behaves, and the first task is a throwaway spike to confirm it on a real iPhone.
- All data stays on the device.

## Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| **A. Native Swift / SwiftUI** | Full access to Core Motion, proximity, actionable notifications, haptics/sound, future DeviceActivity extension. iPhone only. | **Chosen** |
| B. Cross-platform (Flutter / React Native) | Android later, but every core feature needs native Swift anyway. | Rejected: more work, no current benefit |
| C. Web app / PWA | No proximity, no background, no reply-in-notification. | Ruled out: core idea impossible |

## The experience (decided)

### Session

1. **Start:** pick a mode (**Date, Eating, Cinema, Work/Study**) and lay the phone face down. The partner settles in with a playful opening line ("Phone down. Eyes up.").
2. **Pickup:** the phone is lifted / flipped, so the screen comes on already showing the partner reacting, and the pickup count goes up.
3. **Pickup prompt** (same screen):

   ```
   ┌─────────────────────────────┐
   │        😤  (partner)        │
   │  "Hey! What did you grab    │
   │        me for?"             │
   │  How do you feel?           │
   │  😊  😐  😴  😰  😩         │
   │  Why?                       │
   │  [Time] [Message] [Bored]   │
   │  [Photo] [Emergency] [✏️]   │
   │         Pickup #3           │
   └─────────────────────────────┘
   ```

   - Mood: one tap. Reason: one tap; ✏️ opens a free-text field.
   - Both are skippable; the partner notices skips with a playful jab (😒).
   - The partner reacts to the answer: Emergency is forgiven; 😰 + Message gets a gentle reply; 😐 + Bored gets a full sulk.
4. **If you left for another app** before answering, a local notification arrives shortly after with the same question, answerable from the notification (text input + actions).
5. **Put it back down:** the partner calms down, is visibly happy, and may drop a line ("Welcome back. They're still talking to you.").
6. **Long untouched streak:** an occasional proud or teasing line ("40 minutes. I'm impressed. And a little suspicious.").
7. **End:** summary card with pickups, mood/reason breakdown, longest streak, and a playful closing line ("2 pickups at dinner. That's a good dinner.").

### Partner voice

- Playful but honest. Only short lines in the partner's own voice, no real proverbs.
- Lines vary by mode, current mood answers and how the session is going.
- No lines at the pickup moment beyond the reaction and the question.

### Sound, per mode (defaults, user-adjustable per mode)

| Mode | On pickup |
|---|---|
| Work/Study | playful sound (huff / groan / "hey!") + haptic |
| Eating | playful sound + haptic |
| Date | haptic only |
| Cinema | haptic only |

The on-screen reaction happens in every mode.

### Look and feel (from the screen mockups)

Mockups: https://claude.ai/artifact/KV1tEfJMTZKHDfhfkX8GKD (Start, Face down, Pickup, Summary).

- Dark night-blue ground (#15172B, #0E0F1E face down), coral partner (#FF7A59), lilac accent (#B9A7FF). Rounded display font (Fredoka) for headings and partner lines, Inter for body.
- The partner is a drawn round face with expressions: content, asleep (face down), annoyed (pickup), proud (summary).
- **Animated background on every screen**, dimmed (about 45%) so content stays in front. Four silhouette scenes take turns, one at a time, about 5 s each with a fade:
  1. A crowd of 50+ people walking left-to-right and right-to-left, heads down over glowing phones.
  2. A couple at a candlelit dinner, each on their phone.
  3. A student sitting on a stack of books in a library, scrolling.
  4. A close-up phone with a feed scrolling under a thumb.
- Depth of field: far walkers most blurred, middle slightly, near sharp.
- Partner quotes always sit on a solid or frosted panel so they stay readable over the background.
- The background stands still when the phone's Reduce Motion setting is on.
- Silhouette style may be refined later from the owner's AI-generated reference images.

## Calls I made (correct any of these)

- **Ending a session:** an explicit "End session" button; no automatic timeout in v1.
- **What counts as a pickup:** the phone leaves face-down orientation and stays off it for about 1 s (debounced so table bumps don't count). Exact thresholds are tuned during the spike.
- **Partner look v1:** an expressive emoji-style face with a few states (content, sulking, annoyed, happy, proud), not custom illustrated art. Custom character art can come later.
- **History:** a simple list of past sessions with their summaries. No charts in v1.
- **Mood scale:** 5 emojis (😊 😐 😴 😰 😩). Reasons: Time, Message, Bored, Photo, Emergency, Other (text).
- **Language:** English only in v1.
- **Minimum iOS:** 17 (SwiftUI + SwiftData).
- **Storage:** SwiftData, on-device only.

## Left to the builder

- App architecture, file layout, test strategy.
- Motion-detection thresholds and debounce values (from the spike).
- Exact wording of the line pool (dozens of lines per mode and situation), following the voice rules above.
- Sound assets (royalty-free or original) and haptic patterns.
- Visual styling of screens.

## Build order

1. **Spike (throwaway):** verify face-down + proximity + motion detection on a real iPhone over a 30+ minute session.
2. Session engine: start, detect pickup and put-back, end.
3. Partner reactions + pickup prompt (mood + reason).
4. Fallback notification with reply.
5. Per-mode sound settings.
6. Session summary + history.
7. v2: daily Screen Time reaction (DeviceActivityReport extension, Family Controls entitlement).
