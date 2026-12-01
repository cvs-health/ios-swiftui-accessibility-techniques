# App Store Listing

Copy-paste source for the App Store Connect fields for **Accessibility Techniques** ([App Store listing](https://apps.apple.com/app/accessibility-techniques/id6474141089)).

App Store fields do not render Markdown. The blocks below are plain text — paste them exactly as they appear.

## App Name

```text
Accessibility Techniques
```

## Description

```text
Learn how to build accessible iOS apps by seeing the same component done right and done wrong, side by side.

Accessibility Techniques is a working reference of 93 SwiftUI techniques. Every one ships a good and a bad example you can test yourself with VoiceOver turned on, so you hear the difference a proper accessibility label makes and what breaks when focus is not managed. Each technique maps to the WCAG 2.2 success criteria it satisfies.

What's inside
• 93 techniques in a searchable, alphabetical index
• Good and bad examples side by side, each with a Details note explaining exactly why it passes or fails
• Coverage of VoiceOver, Voice Control, Dynamic Type, Dark Mode, Reduce Motion, Increase Contrast, Smart Invert, and more
• Made for iPhone Duo, with a technique showing why native tab bars and toolbars adapt to its displays and custom ones don't
• Written documentation for every technique, linked to the relevant WCAG criteria and Apple's developer docs
• A companion watchOS app

Who it's for
Developers, designers, and QA who need to settle a question quickly, verify a real VoiceOver announcement before shipping, or show a teammate why a pattern fails.

Open source
The full SwiftUI source is on GitHub, so you can read how each example is built and copy what you need. The project also includes a11y-check, a free static analysis tool that scans your own Swift code for accessibility issues — 46 rules across 24 WCAG 2.2 criteria.

https://github.com/cvs-health/ios-swiftui-accessibility-techniques

Issues, suggestions, and contributions welcome.
```

## What's New

Release notes live with the release they describe, in [CHANGELOG.md](CHANGELOG.md) under that version's **App Store Release Notes** heading, so each release has a single source of truth. The current release is `[iOS 26.8]`.

## Keeping this accurate

Two numbers in the description have to be maintained by hand:

| Claim | Source of truth | Current |
| --- | --- | --- |
| techniques | entries in `iOSswiftUIa11yTechniques/iOSswiftUIa11yTechniques/Techniques.swift` | 93 |
| a11y-check rules | `a11y-check --list-rules` header line of the released version (`brew install` 0.7.0) | 46 rules (`main` has 47, not yet released) |
| WCAG criteria | unique criteria across those rules, see below | 24 criteria |

Both are also quoted in [README.md](README.md), `a11y-check/README.md`, `Documentation/A11yCheck.md`, `SKILL.md`, and `A11yCheckView.swift` — update all of them together. To recount the criteria:

```bash
cd a11y-check && swift run a11y-check --list-rules \
  | grep -oE "\[(error|warning|info)\] WCAG [0-9., a-z]+" \
  | sed -E 's/.*WCAG //' | tr ',' '\n' | tr -d ' ' | sed -E 's/[a-z]+$//' \
  | grep -E "^[0-9]+\.[0-9]+\.[0-9]+$" | sort -u | wc -l
```

That reads only the structured WCAG field, ignoring criterion numbers that appear in rule descriptions, and folds `2.4.6b` into `2.4.6` — the `b` suffix is a CVS internal test-case label, not a WCAG criterion.

Check both before submitting. The previous listing claimed 76 techniques for several releases after the count had moved on.

## Wording choices

- **Title Case headings, not ALL CAPS.** Some screen reader verbosity settings spell short all-caps strings out letter by letter, which reads badly on an accessibility app's own listing.
- **"WCAG 2.2", not bare "WCAG"**, matching what the techniques actually map to.
- **The opening line carries the pitch.** Only the first two or three lines show before the "more" link, so they describe what makes the app useful rather than what format it takes.

## Subtitle

30 characters maximum. This is 26:

```text
Good and bad WCAG examples
```

Alternatives, both within the limit:

| Subtitle | Length |
| --- | --- |
| `Good and bad WCAG examples` | 26 |
| `SwiftUI accessibility, tested` | 29 |
| `93 SwiftUI a11y techniques` | 26 |

## Screenshots

App Store Connect takes up to 10 screenshots per display size. Upload all 10 for each iPhone Duo display. From April 2027, iPhone Duo screenshots are required for any app built with the iOS 27.1 SDK or later, and uploading them adds the "made for iPhone Duo" badge to the product page.

| Display | Size (portrait) | Simulator capture |
| --- | --- | --- |
| iPhone Duo outer display | 1398 × 2034 | `xcrun simctl io <udid> screenshot --display=primary` with the device Closed |
| iPhone Duo inner display | 2007 × 2853 | `xcrun simctl io <udid> screenshot --display=primary-1` with the device Open and rotated to portrait |

Both sizes are the simulator's native screenshot size, so no resizing is needed. Capture in light mode at the default (Large) text size, with the status bar set by `xcrun simctl status_bar <udid> override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3`.

The set, in upload order. Five are taken with VoiceOver on and its Caption Panel turned on, so each shows the VoiceOver cursor box around the focused element and, along the bottom of the screen, the text VoiceOver speaks:

| # | Technique | What it shows |
| --- | --- | --- |
| 1 | iPhone Duo | The good native toolbar example. On the outer display the system moves Close and the six actions into the side column; on the inner display in portrait they stay a standard bottom toolbar |
| 2 | Accordions | VoiceOver on, focused on the expanded good `DisclosureGroup` ("Terms and Conditions Button Expanded") |
| 3 | Adjustable Action | VoiceOver on, focused on the good star rating ("Rate your experience 0 star adjustable") |
| 4 | Charts | The good chart with its shape-coded legend, and the Bad Example heading below it |
| 5 | Checkboxes | VoiceOver on, focused on the good single checkbox ("Accept Terms Switch button Unchecked") |
| 6 | Combining Focus | VoiceOver on, one cursor box around the combined John Doe cell ("John Doe, Options Button") |
| 7 | Contrast | The bad examples: low-contrast text, a low-contrast field and button, and hardcoded colors |
| 8 | Drag & Drop | The good reorderable list after tapping Bananas, with Move Up and Move Down showing |
| 9 | Dynamic Type | The bad examples at the Accessibility Large text size, where `.lineLimit(1)` and a horizontal `TextField` truncate |
| 10 | Headings | VoiceOver on, focused on the level 2 Store Hours heading, with the Headings rotor showing. The caption reads "Headings", because VoiceOver announces the rotor setting the moment it changes |

An alternate Headings shot, `alternates/<display>/10-headings-level-caption.png`, has the same focus without the rotor, and its caption reads "Store Hours, Heading level 2". The rotor overlay and a heading-level caption can't appear together: a burst of 12 screenshots from the moment the rotor turned showed "Headings" in the caption in every frame.

**The good and bad charts can't be shown in one screenshot.** Each chart takes most of the screen height, so on both displays the bad chart starts below the bottom edge. The Charts shot shows the good chart and the Bad Example heading instead.

### Capturing with VoiceOver

Turn on the Caption Panel first, in Settings > Accessibility > VoiceOver > Caption Panel. A UI test can do this with `XCUIApplication(bundleIdentifier: "com.apple.Preferences")`, but tap the right edge of the row: tapping the middle lands on the label and leaves the switch off. Wait about 4 seconds after focusing before the screenshot, because the panel fills in as VoiceOver speaks. Turn the panel off again afterwards.

Turn VoiceOver on from a UI test with `XCUIDevice.shared.voiceOverService.enable()` (iOS 27 runtime). To focus an element, step the cursor with `moveForward()` until `currentSpeech().utterance` matches it. Do any tapping (such as expanding the accordion) before turning VoiceOver on: with VoiceOver on, a tap only moves the cursor. Tapping an element with VoiceOver on also moves the cursor, but on the inner display, once the device had been rotated, a tap left the cursor on the Back button. To show the rotor, send `ctrl+opt+cmd+RightArrow` with `typeKey` until VoiceOver says "Headings", and take the screenshot about half a second after the last press: the rotor fades out after that. VoiceOver also announces orientation changes ("portrait flipped"), which can be the current speech right after a rotation.

Check the orientation before every shot. Device Hub's pose and rotate buttons change the orientation of both displays, and the outer display was found in landscape twice during capture without any rotate press in between.

Avoid pages that open with long introductions at the top, pages that bring up the keyboard (Error Validation moves focus into the first invalid field, which is correct but hides half the screen), and the Pickers page's search, which matches Date & Time Pickers first.

## App Preview

App Store Connect takes up to three app previews per device size. iPhone Duo previews use the standard iPhone preview size, **886 × 1920 portrait** or 1920 × 886 landscape, not the Duo's own screen size, and must be 15 to 30 seconds long at 30 fps.

`iPhoneDuo-AppPreview.mov` is 28.6 seconds, 886 × 1920, H.264 High profile level 4.0 at a constant 30 fps, with a silent stereo 48 kHz AAC track. It is seven scenes recorded on the outer display, each scaled into the frame below a short title:

| # | Title | Scene |
| --- | --- | --- |
| 1 | 93 SwiftUI accessibility techniques | Scrolling the technique index |
| 2 | Good and bad examples, side by side | Contrast scrolling from its good examples into its bad examples |
| 3 | See what VoiceOver says | Accordions, the VoiceOver cursor moving to the expanded `DisclosureGroup` with the Caption Panel filling in |
| 4 | Navigate with the rotor | Headings, the rotor turning to Headings on the level 2 heading |
| 5 | One element, one VoiceOver stop | Combining Focus, the cursor landing on the combined John Doe cell |
| 6 | Find what breaks at large text sizes | Dynamic Type at Accessibility Large, scrolling into the truncated bad examples |
| 7 | Made for iPhone Duo | Opening the native toolbar example, whose actions move into the side column |

The video has no VoiceOver audio: `simctl io recordVideo` records the screen only, so the Caption Panel shows the speech instead. To add narration or VoiceOver's own voice, record the Mac's audio output separately and replace the silent track.

Two measured values are below the published targets. The video averages about 2.9 Mbps against a 10 to 12 Mbps target, because the footage is mostly still screens and the H.264 encoder has no minimum bitrate. The silent audio track is set to 256 kbps but encodes to almost nothing. Both are targets rather than stated limits, but if App Store Connect rejects the file, those are the two to look at first.

## Promotional Text

170 characters maximum, and the one field you can change **without submitting a new build** — use it for whatever is newest. This is 160:

```text
New: iPhone Duo. See why native tab bars and toolbars move to the side of the outer display and custom ones don't, tested in every pose and at large text sizes.
```

A neutral evergreen alternative, 153 characters:

```text
Every technique ships a good and a bad example you can test with VoiceOver yourself. Hear the difference, then read exactly why each one passes or fails.
```

----

Copyright 2026 CVS Health and/or one of its affiliates

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at
[http://www.apache.org/licenses/LICENSE-2.0]()

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.

See the License for the specific language governing permissions and
limitations under the License.
