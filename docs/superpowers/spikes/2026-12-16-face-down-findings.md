# Face-down detection spike: findings

Date: 2026-12-16/17. Device: iPhone 15 Pro Max, iOS (current), app in foreground, Debug build signed with a free Personal Team.
Spike: `Spikes/FaceDownSpike` (gitignored). Core Motion device motion at 10 Hz, gravity.z; proximity monitoring on; idle timer disabled. Pickup = z < 0.5 for 1.0 s after having been face down (z > 0.8).

## Runs

| Run | Length | What happened | Result |
|-----|--------|---------------|--------|
| 1 | 25 s | 4 quick flips | 4/4 counted, ~1 s after each lift |
| 2 | 14.4 min | 13.4 min face down untouched, then 6 lifts ~3 s apart, then ~30 s in hand | 0 false pickups while face down; 6/6 lifts counted; no sampling gaps |
| 3 | 28 min | owner locked the phone several times | every gap in samples = phone locked; while the app was on screen, 5/5 pickups counted, none false |

## Findings

1. **Face down is unambiguous.** gravity.z reads exactly 1.00 face down and -1.00 face up; thresholds 0.8 / 0.5 leave a wide margin.
2. **Lift detection is reliable.** Every lift was counted ~1.0 s after it began; lifts 3 s apart counted separately; nothing counted while face down for 13+ minutes.
3. **The foreground app keeps sampling.** With the idle timer disabled, 13.4 min ran with no gaps and no battery drop (85% → 85%).
4. **Proximity is a weak signal.** It reports covered when face down in the foreground, but reports false whenever the app is not active. Not needed for detection; keep it only for screen-off.
5. **Locking the phone blinds the app.** The owner locked the phone out of habit; Core Motion stops while locked, so the app sees nothing until it is reopened. This is a platform limit, not a detection bug.
6. **Not measured:** table bumps on a face-down phone, and a full 30+ min / overnight run (the overnight run was cut by locking).

## Verdict

**Gate passed for detection.** The approach in the spec works while the app is open.

**New design issue (needs a decision):** the v1 app treats leaving the app during a face-down session as a pickup (`appDidEnterBackground`). Locking the phone while it lies face down also triggers that, so a habitual lock would be counted as a pickup, and the rest of the session is unobserved.

## Decision (owner, 2026-12-17): A + B

- **A.** Going to the background while the last sample is still face down (z ≥ 0.8) is a lock, not a pickup. Nothing is recorded; on return to the foreground, one pickup is recorded at the return time and the prompt is shown. Leaving the app after a lift still counts immediately, as before. Cost: a lock-screen glance without unlocking is not seen; if iOS kills the app while it is locked, that unlock is not counted.
- **B.** The face-down screen says: "Leave me open — I can't watch if you lock me."
