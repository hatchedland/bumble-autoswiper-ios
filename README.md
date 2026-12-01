<p align="center">
  <img src="assets/logo.svg" alt="iOS Swipe Automation logo" width="168">
</p>

<h1 align="center">iOS Swipe Automation</h1>

<p align="center"><b>Hands-free Bumble swiping on your iPhone, paced like a person.</b></p>

<p align="center">
  An XCUITest that swipes through Bumble on a connected iPhone, shaped after published touch research.
  Swipes lean right (about 1–2 left for every 10 right), start from the thumb's natural zone, curve the
  way a thumb does, and vary in speed. It sometimes scrolls through a profile before deciding, pauses
  like a person reading, and takes breaks between sessions. It runs until you press Ctrl+C.
</p>

<p align="center">
  <img alt="platform" src="https://img.shields.io/badge/platform-iOS%2017%2B-7c3aed?logo=apple&logoColor=white">
  <img alt="swift" src="https://img.shields.io/badge/Swift-6-7c3aed?logo=swift&logoColor=white">
  <img alt="xcode" src="https://img.shields.io/badge/Xcode-required-7c3aed?logo=xcode&logoColor=white">
  <img alt="framework" src="https://img.shields.io/badge/XCUITest-UI%20automation-22c55e">
  <img alt="risk" src="https://img.shields.io/badge/use%20at-your%20own%20risk-ef4444">
</p>

<p align="center">
  <a href="#requirements">Requirements</a> ·
  <a href="#one-time-setup">Setup</a> ·
  <a href="#running-it">Running it</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#troubleshooting">Troubleshooting</a>
</p>

<p align="center">
  <a href="#running-it"><img alt="Quick start: ./run.sh" src="https://img.shields.io/badge/QUICK%20START-.%2Frun.sh-5865f2?style=for-the-badge"></a>
</p>

> **Heads-up:** Bumble's terms don't allow automated swiping. Using this could get your account restricted or banned. The randomness lowers that risk but doesn't remove it.

---

## Requirements

- A Mac with **Xcode** installed in `/Applications/Xcode.app`. Open it once so it can install its extra components.
- An **iPhone on iOS 17 or later**, with Bumble installed and logged in.
- An **Apple ID signed in to Xcode**. A free account works.
- A USB cable. Wi-Fi pairing also works once the phone has been paired.
- Optional: [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`). You only need it if you edit `project.yml`. If it's installed, `run.sh` regenerates the Xcode project automatically.

---

## One-time setup

### 1. Set your signing team
The project doesn't include a signing team, so each person uses their own. Find your Team ID (10 characters) in Xcode → Settings → Accounts → select your Apple ID → the team listed there.

Save it once in a `.env.local` file in this folder. Git ignores that file, so it's never committed:

```bash
echo "DEVELOPMENT_TEAM=YOUR_TEAM_ID" > .env.local
```

Or pass it on each run:

```bash
DEVELOPMENT_TEAM=YOUR_TEAM_ID ./run.sh
```

`run.sh` stops with a short explanation if no team is set. The app's bundle ID includes your team ID (`com.swipeautomation.<TEAM>.HostApp`), so it's unique to you and automatic signing works.

### 2. Prepare the iPhone
1. Connect the iPhone to the Mac and tap **Trust This Computer**.
2. Turn on **Developer Mode** in Settings → Privacy & Security → Developer Mode. The phone restarts; confirm when it asks.
3. Run the script once (see below). The first run installs a small helper app. If the run fails with an "untrusted developer" error, go to Settings → General → VPN & Device Management, tap your Apple ID, and choose **Trust**. Then run it again.

### 3. Make the script executable
```bash
chmod +x run.sh
```

---

## Running it

1. Unlock the iPhone and open Bumble on the swipe screen.
2. From this folder, run:

```bash
./run.sh            # swipe forever, ~15% left
./run.sh 0 10       # swipe forever, ~10% left
./run.sh 100        # stop after 100 swipes, ~15% left
./run.sh 100 20     # stop after 100 swipes, ~20% left
```

| Argument | Meaning | Default |
|---|---|---|
| 1st: `count` | Number of swipes. `0` means run until stopped. | `0` (forever) |
| 2nd: `left_pct` | Chance (0–100) that a swipe goes left. | `15` |

To set the left percentage but still run forever, pass `0` as the count.

Sessions and breaks are set with environment variables, in minutes, as `N` or `A-B`:

```bash
SESSION_MINUTES=5-20 BREAK_MINUTES=10-40 ./run.sh   # the defaults
SESSION_MINUTES=3-8 ./run.sh                          # shorter sessions
BREAK_MINUTES=0 ./run.sh                              # never take breaks
```

| Variable | Meaning | Default |
|---|---|---|
| `SESSION_MINUTES` | How long it swipes before taking a break | `5-20` |
| `BREAK_MINUTES` | How long each break lasts. `0` turns breaks off. | `10-40` |

3. Each swipe and break is printed as it happens:
```
Swipe 1: right
Swipe 2: right (scrolled profile 2x)
Swipe 3: left
...
Break: 23 min after session 1 (64 swipes so far)
Session 2 started
```

4. Press **Ctrl+C** in the terminal to stop.

Keep the phone unlocked and Bumble in the foreground while it runs, including during breaks. Turn off Auto-Lock (Settings → Display & Brightness → Auto-Lock → Never) and plug the phone in.

---

## How it works

```
.
├── run.sh                        # finds the iPhone, runs the test, prints each swipe
├── project.yml                   # XcodeGen spec (source of truth for the Xcode project)
├── SwipeAutomation.xcodeproj/    # generated from project.yml, committed so XcodeGen is optional
├── HostApp/                      # empty app; Xcode UI tests need a host to run from
├── SwipeUITests/
│   ├── PacedGestureTests.swift   # the run loop: brings Bumble forward, swipes, logs
│   ├── SwipeGesture.swift        # shapes one drag: card swipe or profile scroll
│   ├── HumanBehavior.swift       # pauses, profile browsing, session and break lengths
│   └── SwipeConfig.swift         # reads count, left %, session and break settings
└── assets/logo.svg
```

- `run.sh` finds the first paired iPhone and runs `xcodebuild test`. Your settings reach the test as environment variables (`TEST_RUNNER_SWIPE_COUNT`, `TEST_RUNNER_SWIPE_LEFT_PCT`). The script exits with xcodebuild's own exit code, so a failed run is reported as a failure.
- The test brings Bumble (`com.moxco.bumble`) to the foreground, then repeats for each profile:
  1. **Browse (sometimes).** About 1 in 3 profiles gets scrolled through, 1–4 times, with a reading pause on each section. Then it scrolls back to the top.
  2. **Decide.** It pauses the way people do, mostly 1–5 s, with the occasional long look of 4–15 s.
  3. **Check.** It stops if Bumble is no longer in the foreground, instead of swiping on another app.
  4. **Swipe.** The swipe goes left about 15% of the time, starting in the right thumb's resting zone (right of centre, lower half).
  5. **Settle.** It waits 0.6–1.4 s for the card animation to finish.
- Every session runs for a random length, followed by a random break, then Bumble is brought forward again.

### What the research says, and what's used

| Finding | Source | How it's used |
|---|---|---|
| A swipe's start/end points, duration, speed and direction differ from person to person and from swipe to swipe | [Touchalytics](https://arxiv.org/pdf/1207.6231) (Frank et al., 2013) | All of these are randomised per swipe within realistic ranges |
| A one-handed thumb pivots from the grip and moves in an arc | [Thumbs-Up](https://hci.cs.umanitoba.ca/assets/publication_files/p103-hasan.pdf) (UIST 2016) | Swipes start right of centre in the lower half. Left swipes curve up and are shorter; right swipes curve down |
| Reaction and reading times are right-skewed: mostly short, sometimes long | General HCI timing research | Pauses use a log-normal distribution instead of an even spread |
| Most swipes are quick flicks | Touchalytics speed features | 80% of swipes are fast (900–2200 pt/s), 20% slow (350–700 pt/s), and 15% hold briefly before lifting |

**Limits:** XCUITest can only make straight drags at a constant speed. Curved paths, speed changes within a swipe, fingertip size and pressure can't be set through Apple's public API. Touchalytics found fingertip size and pressure among the most telling features. None of this guarantees Bumble won't flag the account.

- The gesture ranges are in `SwipeGesture.swift` and the timing and browsing odds are in `HumanBehavior.swift`, so each is tuned in one place.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `No paired iPhone found` | Plug in and unlock the phone, accept *Trust This Computer*, and check that Developer Mode is on. |
| `Set your Apple Team ID` message, or signing / provisioning errors | Set `DEVELOPMENT_TEAM` (see setup step 1), and make sure your Apple ID is added in Xcode → Settings → Accounts. |
| "Untrusted Developer" on the phone | Settings → General → VPN & Device Management → trust your Apple ID. |
| Nothing prints for a while | The first run builds the project, which can take a minute. Swipe lines start once the test is running. |
| Run stops with "Bumble left the foreground" | Something took over the screen, such as a call, a notification you tapped, or the app switcher. Reopen Bumble and run again. |
| Swipes happen on the wrong screen | Inside Bumble the script swipes blindly. It doesn't detect match pop-ups, "out of swipes" screens or ads. Check on it now and then, and stop it with Ctrl+C if Bumble shows something other than profile cards. |
| `xcodebuild: error: ... DEVELOPER_DIR` | Install Xcode in `/Applications`, or run `DEVELOPER_DIR=/path/to/Xcode.app/Contents/Developer ./run.sh`. |
