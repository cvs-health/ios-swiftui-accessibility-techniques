# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## Versioning

This repository ships two products on independent release schedules, so they have independent version lines:

| Product | Scheme | Released via | Current |
| --- | --- | --- | --- |
| iOS app | `26.x` | App Store | **26.8** |
| `a11y-check` CLI | semver | Homebrew and git tags | **0.8.1** (tag) |

Rules:

- **A version header means something shipped.** Create `## [iOS 26.7]` only when a build is submitted to the App Store, and `## [a11y-check 0.5.0]` only when the CLI is tagged and released. Ordinary commits never get a version.
- **Prefix the product**, so `26.x` and `0.x` headers cannot be confused for one another.
- **One `## [Unreleased]` section, undated.** Everything accumulates there until it ships. Do not add a new dated `[Unreleased]` header per batch of work — that is how this file ended up with six of them, and how the `26.7`, `26.8`, and `26.9` headers below came to describe work that was never released to the App Store (`26.9` is CLI-only changes filed under an app version number).
- At release time, rename `[Unreleased]` to the version header for the product that shipped, move any entries belonging to the *other* product into a fresh `[Unreleased]`, and start over.

## [Unreleased]

iOS app changes made after 26.8 shipped, not yet in the App Store.

### iOSswiftUIa11yTechniques

#### Added

- **iPhone Duo: new bad example, a native toolbar with custom view items** (`IPhoneDuoView.swift`, `Documentation/IPhoneDuo.md`). The page now has a native `.toolbar` whose six bottom-bar actions are `Button`s with a custom `VStack` label: an `Image` above a caption `Text`. Measured on the iPhone Duo outer display (iOS 27.2): Close moves to the top of the side column, but the actions stay in a horizontal bottom bar. Only four fit, Share, Favorite, Comment, and Print, and the system puts Duplicate and Delete behind a More overflow button in the side column, so one group of actions is split across two edges of the screen. The accessibility tree, the More menu items, and the Large Content Viewer were all correct. Long-pressing Share showed the large icon and title in both the custom-view and the native toolbar. The captions stayed 36 pt tall at the largest accessibility text size while the article title grew from 38 to 205 pt, but because the Large Content Viewer covers them, the page doesn't report that as a defect.

- **New iPhone Duo technique** (`IPhoneDuoView.swift`, `Documentation/IPhoneDuo.md`). Four examples, each opened full screen: a native `TabView` and a custom `HStack` tab bar, and a native `.toolbar` and a custom `HStack` top bar and bottom toolbar. On iPhone Duo the system moves native bars into a column on the side of the display when the device is closed and on the inner display in landscape. It doesn't move custom bars, so they stay horizontal in every pose. Measured on the iPhone Duo simulator running iOS 27.2, on the 466 × 678 pt outer display:

  - **Native `TabView`**: a side column that stays the same size at every text size, so the list keeps the full height of the display.
  - **Custom tab bar** pinned with `.safeAreaInset(edge: .bottom)`: 100 pt tall at Extra Extra Large text and 261 pt at the largest accessibility size, where the tab names break in the middle of words and about 3 list rows are visible against about 6 with `TabView`.
  - **Native `.toolbar`**: Close at the top of the side column, then six 38 × 38 pt actions, unchanged at the largest accessibility size.
  - **Custom toolbar**: the two bars take 138 pt at Extra Extra Large text and 173 pt at the largest accessibility size. A fixed row of six icon buttons has no overflow menu, so at that size the Share button starts 13 pt past the leading edge of the screen and is partly cut off. In landscape on the outer display, the bars leave room for about two lines of the article.

  Both custom bars pass `a11y-check`, and their accessibility trees are correct: buttons are named, and the tab bar has `.isTabBar`, a label, and `.isSelected` on the current tab. The page says so, because nothing in the tree shows the failure. It only shows on screen, in specific poses and text sizes. On the inner display in portrait, the native bars stay at the top and bottom, as Apple documents. The partially open pose was tested and didn't change any of these layouts in landscape.

  `a11y-check`'s `missing-navigation-title` flags a `List` or `ScrollView` subview that sets its own `.navigationTitle` once the title is removed from the `NavigationStack` root, and flags the root once the title is moved into the subview. So the page sets the title in both places, with the same string.

- **Page Titles documents the iOS 27 shrink-to-fit regression** (`Documentation/PageTitles.md`). A `.navigationTitleFitsWidth()` modifier and demo screen were added and then **reverted**: they worked at the `NavigationStack` root but not on a pushed screen, which is the only way the demo was reachable, so the technique was withdrawn rather than shipped broken. What remains is the measurement.

  **The regression itself is confirmed.** Running this app unmodified on both runtimes, its own 46-character title renders in full and visibly shrunk on iOS 26.5 and as `List of Accessibility T…` on iOS 27.0. A runtime walk finds an identical hierarchy on both — one `UILabel` under `NavigationBarLargeTitleView` — but the label reads back `adjustsFontSizeToFitWidth == true` on 26.5 and `false` on 27.0: iOS 27 no longer applies `UIAppearance` values to it.

  **Why the direct-assignment workaround was withdrawn.** Setting the properties on the label directly works at the stack root, which is how it was first verified — and that verification was wrong, because the demo screen is reached by `NavigationLink`. On a pushed screen the title label does not exist when the view appears (probed: 0 labels), and once it does exist at +0.1s nothing re-triggers the assignment, so it stays `false`. Adding an observer to the navigation bar to re-run on each bar layout did not fix it either. The doc now records this as unresolved and points at the two approaches that do work: an in-page `Text` heading, or shorter title copy.

  **Also measured:** large titles do not wrap. They truncate like inline ones and the bigger font fits *fewer* characters — about 21 against 40 for a 49-character title — so changing `navigationBarTitleDisplayMode` makes it worse, not better. And the truncation is visual only; VoiceOver reads the whole title either way.

  **The one-line `UIAppearance` form in `iOSswiftUIa11yTechniquesApp.init()` is inert on iOS 27.** It is kept, since it still works on 26 and earlier, but its comment now says so. The regression was isolated by running the same unmodified app on both runtimes: this repo's own 46-character title `"List of Accessibility Traits (except .isModal)"` renders in full and visibly shrunk on iOS 26.5, and as `List of Accessibility T…` on iOS 27.0.

  **The cause is narrower than "SwiftUI stopped using UIKit".** A runtime walk of the key window finds an identical hierarchy on both OSes — one `UILabel` under `NavigationBarLargeTitleView`, same four `bar.subviews` classes (`NavigationBarContentView`, `NavigationBarLargeTitleView`, `_UIBarBackground`, `_UIPointerInteractionAssistantEffectContainerView`). The single difference is that the label reads back `adjustsFontSizeToFitWidth == true` on 26.5 and `false` on 27.0 from the same code: iOS 27 no longer applies `UIAppearance` values to that label. Since the label is still there, the modifier sets the properties on it directly.

  Three things came out of measuring rather than reasoning:

  - **Switching `navigationBarTitleDisplayMode` is not a fix and makes it worse.** With a 49-character title, `.inline` shows about 40 characters and `.large` about 21 — large titles do not wrap, and the bigger font fits less.
  - **`minimumScaleFactor` must be low enough for the string.** Set directly but floored at `0.5`, the same title still truncated at about 36 characters; `0.3` fits it, so that is the default.
  - **`lineBreakMode = .byClipping` is a trap.** It removes the ellipsis, so a title that still overflows at the minimum scale is cut mid-word instead — worse than truncating. The modifier leaves the break mode alone.

  The documentation states the cost plainly: at `0.3` the title renders at 30% of its normal size, which is hard to read and interacts badly with large Dynamic Type, so a shorter title or an in-page heading is preferable where the copy allows one. It also notes the truncation is visual only — VoiceOver reads the full title either way — and that reading a private view hierarchy means this can break again the same way the `UIAppearance` approach did.

- **New Swipe Actions technique** (`SwipeActionsView.swift`, `Documentation/SwipeActions.md`). Both examples are an iOS Mail inbox with the same three `.swipeActions` — Delete, Flag, Mark as Read. The good example adds the `Select` button: it sets `EditMode` to `.active` through `.environment(\.editMode, $goodEditMode)`, the `List(selection:)` rows become single-tap selection targets, and a visible action bar runs the same three actions on the selection. The bad example has the swipe actions and no `Select` button, so the only way to reach Delete, Flag, or Mark as Read is a horizontal drag — 2.5.1 Pointer Gestures and 2.5.7 Dragging Movements.

  **The VoiceOver Actions menu is not the alternative, and that is the point of the page.** Verified rather than assumed: hosting the view and walking the accessibility tree shows SwiftUI attaches `accessibilityCustomActions` to each row for free, so the bad example's rows announce "Actions available" and expose Delete, Flag, and Mark as Read to VoiceOver, Switch Control, Full Keyboard Access, and Voice Control — while still failing 2.5.1, which is written for a single pointer and no assistive technology at all. This is why the page carries no `.accessibilityAction`: adding it to a row that already has `.swipeActions` duplicates every action in those menus. The existing [Accessibility Actions](iOSswiftUIa11yTechniques/Documentation/AccessibilityActions.md) page covers the other case, where a hand-rolled `DragGesture` publishes nothing and the modifier is required.

  Two details came out of running `a11y-check` against the page rather than from writing it:

  - `missing-accessibility-hint` reads the modifier chain that holds `.swipeActions`, so an `.accessibilityHint` applied inside the row's own `@ViewBuilder` does not count. The hint sits at the call site, on the same chain.
  - The message subject was styled `.font(.subheadline)`, which `heading-trait-missing` treats as a heading font — a subheading is a heading — and reported against the row's `.accessibilityElement(children: .combine)` container. A message subject is not a heading, so the fix was the font: `.callout` is the same visual tier without the claim.

  **The swipe buttons are title-only, not `Label(_:systemImage:)`, and that was measured rather than chosen.** On iOS 27.0 a `Label` inside `.swipeActions` shrinks the Button to its 50×50 glyph and lays the title out as a sibling *below and outside* the button's bounds — `Button[Delete] frame=(310, 673.3, 50, 50)` with `StaticText[Delete] frame=(312.7, 727.3, 44.7, 18)`. VoiceOver stops twice per action and the second stop is a dead text element with the same name, no button trait, and nothing to activate. A title-only button contains its caption instead — `Button[Delete] frame=(291, 669.3, 68.7, 80)` with the text at `(303, 700.3, 44.7, 18)` inside it — and a VoiceOver walk over the revealed actions confirms one stop each, announced "Delete, Calendar Button". Nothing at the call site can hide SwiftUI's caption, so the form of the button is the only lever available. Both examples use the title-only form, so the `Select` button stays the only difference between them.

  **Switching to title-only exposed a defect the `Label` form had been hiding from `a11y-check`.** `duplicate-button-label` reads `Button("literal")` and so never saw a title supplied through a `Label`'s first argument; with the titles inline it immediately reported both lists — four rows each carrying a Delete button named only "Delete". Each swipe action now names its row, `"Delete, \(message.sender)"`, with the visible title leading so the accessible name still starts with the visible label for 2.5.3. Worth noting iOS Mail itself does not do this, because only one row's actions are revealed at a time; the context is added here because it costs nothing and the rule is right that the names are otherwise indistinguishable.

  **A rotor-selected custom action cannot be activated from automation, while an ordinary button can.** Now documented in `Documentation/VoiceOverAutomationTesting.md` under a new *Activating an element* section, since it is a property of the API rather than of this page. `ctrl+opt+downArrow` cycles the Actions rotor and the utterance confirms the selection moving (`Mark as Read` → `Flag` → `Delete`), but six attempts failed to perform it: `ctrl+opt+space` as a character and as `XCUIKeyboardKey.space`, `ctrl+opt+enter`, `ctrl+opt+shift+space`, an element `doubleTap()`, and a `doubleTap()` on a pre-resolved coordinate with no tree query between selecting and tapping — a snapshot clearing the rotor state was the suspected confound, and it was not. Cycling kept working between each attempt, so keystrokes reached VoiceOver throughout. The last run shows the mechanism: the row came back announced as `selected`, so the double tap ran the element’s **default** activation and the pending custom action was ignored. A synthesised double tap is a direct touch, not one routed through the VoiceOver cursor’s action state. A plain button does activate, via `doubleTap()` and only `doubleTap()` — `tap()` moves the cursor and activates nothing. Custom actions are therefore assertable but not performable. Full Keyboard Access is not an escape hatch either, for a different reason: its Actions menu is `Tab + z` — Tab *held* as a modifier — and `XCUIKeyModifierFlags` offers only CapsLock, Shift, Control, Option, Command and Function, so `typeKey` cannot express it and FKA’s action menu cannot be driven from a UI test at all. Read from the iOS 27 SDK header rather than inferred from a failed run.

  The demo inbox uses generic senders — Order Updates, Calendar, Newsletter, Billing — rather than branded ones, so the page reads as a Mail inbox and not as any particular app.

  Swipe action labels are always white, so the three tints are fixed at `#DC143C`, `#B85900`, and `#0055B3` rather than following the colour scheme — `role: .destructive` alone gives white on `.systemRed` at 3.26:1. The row's unread dot and flag glyph do follow the scheme, because they sit on the list background rather than on their own fill.

### a11y-check

#### Changed - 2026-12-10

- **Homebrew now installs the latest release, not `main`** (`Formula/a11y-check.rb`). The tap's formula only had a `head` spec, so every install, including the README's `brew install --HEAD`, built whatever `main` was that day, and `brew upgrade` never found anything to upgrade. The release pins for 0.8.0 and 0.8.1 had gone into `a11y-check/homebrew/a11y-check.rb`, which no tap reads. That copy is deleted, and its pin and test moved into the real formula, pinned to `0.8.1`. `brew install cvs-health/ios-swiftui-accessibility-techniques/a11y-check` now installs 0.8.1, and `brew upgrade a11y-check` picks up later releases. `--HEAD` still builds `main`. Existing `--HEAD` installs stay on `main` until uninstalled and installed again, which both READMEs now say, along with `brew upgrade --fetch-HEAD` for anyone who wants to stay on `main`. The build plugin's "not found" warning now suggests the release install too.

#### Fixed - 2026-12-10

- **`--version` no longer says `-dirty` on a clean Homebrew build** (`generate-build-info.sh`, `Formula/a11y-check.rb`). Homebrew copies the checkout before building, so every file has a new modification time, and `git diff-index` read them all as modified without a refreshed index. The first stable 0.8.1 install reported `3d70635-dirty`. The script now runs `git update-index -q --refresh` before checking. The formula runs it as well, since the 0.8.1 tag has the old script; that install now reports `0.8.1 (3d70635 2026-12-10)` and passes `brew test`.

## [a11y-check 0.8.1] - 2026-12-10

### a11y-check

#### Fixed

- **`label-in-name` no longer mistakes helper text for a control's visible label** (`Rules/LabelInNameRules.swift`). The adjacent-label check compared a field's accessible name only against the `Text` directly above it. A common form layout puts a bold label, then a line of secondary helper text, then the field, and also sets the helper text as the field's `.accessibilityHint`. In that layout the check read the helper text as the label and reported a 2.5.3 failure on correct code: `TextEditor` labelled "Clipboard text" under `Text("Clipboard text")` and `Text("Enter text to add to history.")` was flagged because its name didn't begin with "Enter text to add to history.". The check now looks at the unbroken run of up to three `Text` siblings directly above the control. It skips any that equal the control's own `.accessibilityHint` and passes if the name begins with any of the rest. A non-`Text` sibling still ends the run, and a real mismatch with the label above the helper text is still reported. Three tests cover the reported layout, a mismatch behind helper text, and a run broken by a `Divider`.

## [a11y-check 0.8.0] - 2026-12-04

### a11y-check

#### Added

- **New rule `texteditor-missing-label`** (error, critical, WCAG 3.3.2 / 4.1.2) — 2026-12-04. `textfield-missing-label` only looked at `TextField` and `SecureField`, so an unlabelled `TextEditor` was never reported by any rule. It is the starker case: `TextEditor` has no title or placeholder parameter, so a bare `TextEditor(text:)` has no accessible name at all and VoiceOver announces only "text view" and its contents. A `Text` above it, or one overlaid in a `ZStack` as a fake placeholder, does not name it.

  It credits exactly the patterns the TextField rule credits — `.accessibilityLabel()` on the editor or in a following statement (including a chain split by `#if`), or an enclosing `LabeledContent("…")` — through a shared `isLabelled` helper, so the two cannot drift apart.

  **Its own ID rather than more types on `textfield-missing-label`**, because `severity_overrides` works per rule ID: folded in, a codebase already gating on the TextField rule could not demote the new findings without also demoting TextField. Measured on first run across all 20 `TextEditor` call sites in flagship and aetnahealth: 9 findings, 5 real (flagship `MultilineTextField`, `QuestionTextEditorView`; aetnahealth `TextViewAnatomy`, `NotesEditor`, OmniSearch `FeedbackView`); 1 false positive of the TextField rule's known wrapper mode (`WritingReviewsScreen`'s `TextInputField`, labelled at its call site); 2 in example-app-only debug code (`WebAuthenticationSessionView`); 1 unverified (`TextView`, whose outer `.accessibilityElement(children: .combine)` may take its name from a sibling `Text(title)`). All 11 unflagged sites are correctly labelled or excluded by config — no misses.

- **New rule `hidden-label-text`** (warning, serious, WCAG 1.3.1). Flags `.accessibilityHidden(true)` on visible label text — the pattern of moving a field's label onto the control with `.accessibilityLabel` and hiding the visible copy so VoiceOver stops saying it twice.

  It reads as a de-duplication fix and is the opposite. The label is still on screen, so hiding it deletes content from the accessibility tree that sighted users can read: swiping through the form steps over it, Voice Control users cannot speak it to reach the field, a braille user reading line by line loses it, and if the control's `.accessibilityLabel` is later edited or dropped there is nothing left. The web has exactly the same duplication — `<label for>` names the input *and* remains readable as text, `aria-describedby` is spoken on focus as well as being visible — and does not hide anything to avoid it. Hearing a label twice is not a WCAG failure. Hiding it is, under 1.3.1 Info and Relationships.

  Scoped by **measurement, not assumption**, after `heading-trait-missing` turned out to be 21% precise on one of the two apps it was tried against. The candidate was run across the retail flagship app and every finding classified by hand: 21 findings, 18 true positives, 3 false positives. The false positives fell into two shapes, both fixed rather than tolerated, which took it to **18 of 18** on that codebase:

  - Two were **struck-through original prices**. A `Text` under `.strikethrough()` read aloud claims to *be* the price, and no assistive technology conveys the strikethrough, so hiding it and announcing the real price elsewhere is the better technique. Excluded. `strikethrough` was not in `ModifierCollector`'s tracked set, so the first attempt at this exclusion silently did nothing and the count stayed at 21 — the same gap that had blinded the heading rule to custom typography modifiers. It is tracked now, because strikethrough carries meaning no assistive technology can render and other rules will want to see it.
  - One was the content of a **`.placeholder { ... }` overlay**, the common idiom for styling a `TextField` placeholder that SwiftUI will not let you style. The field underneath already carries the name, so hiding the visual copy is right — leaving it visible is what makes VoiceOver say it twice. Excluded, and it opens no hole: a field with a placeholder and *no* name of its own is still reported by `placeholder-only-label`, at critical.

  Two guards keep it off the legitimate uses. It fires only on **wordy** text — more than one word, or a literal longer than three characters — so badge counts (`Text("3")`) and glyphs are left alone, including the ones this repository's own `AccessibilityHidden` demo page relies on. And it skips text inside an `.accessibilityElement(children: .combine)` or `.ignore` ancestor, where the child is not an element of its own and hiding it changes nothing observable. An expression the checker cannot resolve (`Text(Localized.legalSex)`) counts as wordy, since a localised field label is far more common than a localised glyph.

  What the 18 are is the argument for the rule existing: hidden `State` and `Legal sex` field labels, a hidden `questionText` — the question itself — on two clinical questionnaires, a hidden character-limit instruction, a hidden list title, and `RoundedTextFieldWithTitle`, which hides a text field's own title for every caller. Two scanner result rows are worse than the rule can say: in `viewForProduct` the image, title, price and disclaimer are *each* hidden while the row carries `.accessibilityAddTraits(.isButton)` and no label of its own, leaving a button with no name at all.


- **New rule `label-contains-role`** (warning, serious, WCAG 4.1.2). Flags an authored `.accessibilityLabel()` that spells out a role a trait would convey — `"\(tab.title) tab"` on a Button built to look like a tab. The role becomes text rather than semantics: it never reaches the Rotor, the system does not localise it, and it survives no change to the control.

  **The word list is gated on whether a trait exists to carry the word**, probed against the iOS 27.1 SDK rather than assumed. Reportable: `link` (`.isLink`), `tab` (`.isTabBar` + `.isSelected`), `toggle` and `switch` (`.isToggle`), `search field` (`.isSearchField`). Never reported: `menu`, `picker`, `checkbox`, `radio button`, `slider` — there is no `.isMenu` or `.isPicker` in `AccessibilityTraits` at all, and no `.isCheckbox`, `.isRadioButton` or `.isSlider` either, so a custom menu or picker has nothing to apply and the word in the name is its author's only mechanism. VoiceOver never announces "menu" or "picker" as a role regardless; a `Menu` announces as a Button.

  That gate is the whole rule. A blanket version of this — the same word list `value-contains-role` uses — was measured first across aetnahealth-ios, digital-flagship-ios and pcw-retail-app: **42 findings, 0 true positives.** Every one was a word naming what a control *reaches* rather than what it *is*: 38 `"Theme picker"` on a `Menu`'s icon, 2 `"Debug menu"` on a Button that opens one, and 2 `"Connect to the internet to link your health records"` where `link` is the verb. Dropping the five traitless words removes the first two shapes structurally; the third needs the position guard below.

  **Position decides whether a word is a claim.** A role claim is appositive — trailing, or its own comma-delimited unit, the way VoiceOver appends it. So `"Settings tab"` and `"Home, Tab, 1 of 5"` report while `"…to link your health records"` does not. A word-count guard would not have done this: the fake tab that motivated the rule is a long interpolated string. Interpolation is read as an opaque placeholder rather than elided, which matters in both directions — `"\(tab.title) tab"` keeps its trailing word and reports, while `"Switch \(deviceName)"` does not, because something follows the verb. Reading `firstStringArgument` would have collapsed both to a trailing match and invented a false positive out of a correct label.

  **Duplication and mismatch are different defects with different fixes**, so the rule resolves the element from the modifier chain rather than from the view loop. `"Terms link"` on a `Link`, or on anything already carrying `.isLink`, is redundant — delete the word. `"Terms link"` on a plain `Button` claims a role the element lacks, and there the word is the *evidence* rather than the defect: the author is naming the semantic they meant. That half is why the check is element-independent, and it closes a real blind spot — `button-used-as-link` only fires on an unconditional `openURL`, so navigation through a coordinator or a callback is invisible to it by design and the label is the only remaining signal. Its gate is now shared (`ButtonUsedAsLinkRule.reportsAsLink`) so a Button it already reports is skipped here instead of reported twice.

  Resolving the element from the chain was not optional. `ModifierCollector` hands the same modifier to every view in an enclosing chain, so a label written on a Button inside a VStack arrives under both, and under the `Text` in the Button's own label closure. Taking the loop's view named whichever was detected first — the first draft said *"VStack does not have it"* about a label on a Button, ran the `button-used-as-link` dedup against a `Text` that could never match it, and would have called a label on a `Link` a mismatch.

  Measured on the three apps: **4 findings, 4 actionable, 0 false positives.** `AdaptativeSegmentedControl` writes `"\(item.rawValue), Tab, \(tabIndex) of \(tabs.count)"` with `.isSelected` but no `.isTabBar` anywhere in the file; pcw's `HomeScreenView` writes `"\(tab.title) tab"` with `.isButton` and `.isSelected` but, again, no `.isTabBar`; and both apps' `ToggleableRefinementRow` labels a `PSToggle` `"\(refinementName) filter switch"`. Shipped as a **warning**, not an error — four true positives is a thin sample to gate on, and `severity_overrides` is the promotion path once a codebase has measured its own precision. A design-system wrapper needs `view_aliases` to be classified as duplication rather than mismatch; without it the finding stands but names the wrapper as lacking the role.

- **Standalone Xcode audit project** (`Examples/XcodeAuditProject`). An aggregate target that compiles nothing and only runs the scan, so findings land in Xcode's Issue Navigator without building the app or editing its `project.pbxproj`. Documented as "Option C" alongside the SPM plugin and Run Script phase.

  The existing integrations both attach to a real target, which is right for enforcement and wrong for the review that comes first: on a large app it is minutes per look, and it needs a project edit you will want to revert. Reviewing an existing codebase for false positives is a different job from gating new code, and it now has its own tool.

  Its README records three mistakes that each produce a **silent** wrong answer rather than an error, all three hit while building it:

  - **`--base-path` makes paths relative.** Right for SARIF and GitHub annotations; wrong for Xcode, which resolves diagnostics by absolute path. The build succeeds and the Issue Navigator stays empty.
  - **A script phase printing `error:` and exiting 0** makes Xcode add *"Command PhaseScriptExecution emitted errors but did not return a nonzero exit code"* at the top of the audit. The obvious fix — downgrade everything to `warning:` — is the wrong one: the error/warning colouring is how you triage a few thousand findings, and it was missed immediately when tried. The example keeps `error:` and documents the one spurious line as expected, with `A11Y_SEVERITY=warnings` available for anyone who prefers a clean badge.
  - **Auditing with a stale binary.** Fewer findings, and it looks like it worked. One project vendored a months-old build for weeks; an audit against it would have mis-measured several rules, one of which reported 133 findings where the current version reports 1. The script prints `--version` with the results for that reason.

- **`font_modifiers` config option.** Names extra modifiers that carry a font, beyond `.font()`, and the same names are read as initialiser argument labels. With the existing `view_aliases`, the font rules can finally see a design system's own typography:

  ```yaml
  options:
    view_aliases:   { PSText: Text }
    font_modifiers: [pulseFont]
  ```

  Measured on one real app (~900 SwiftUI files), `heading-trait-missing` could not see its headings at all:

  | Form | Occurrences | Read before |
  |---|---|---|
  | `PSText(_, font: .heading*)` | 804 | no |
  | `.pulseFont(.heading*)` | 307 | no |
  | `.font(.heading*)` | 0 | yes — the only form read |

  The rule already matched the token *names*: `.headingXXL` hits the existing heuristic. The gap was entirely the **form the font arrives in**, which is why it never presented as a tuning problem — the app had over a thousand design-system headings and the rule reported 82 findings, none of them on one.

  With both keys set it reports 835, and precision rises rather than falls. A hand-classified sample put the design-system-token findings at ~70% clearly valid, ~90% including borderline, against 17-of-82 (~21%) for the previous set: the added findings sit on tokens whose names unambiguously say "heading", where the old population was dominated by Apple and legacy tokens whose intent is genuinely ambiguous. No new false-positive mode appeared — the two shapes seen are a data value rendered at heading size (`item.price` at `.cncHeadline`) and a legacy token whose *name* contains "headline" over body copy. `heading_font_deny` remains the lever for those.

- **Added and then removed a `heading-trait-on-non-heading` rule before any release.** It was the inverse of `heading-trait-missing` — body copy carrying `.accessibilityAddTraits(.isHeader)`, which puts non-headings in the VoiceOver heading rotor — and six defects in the backlog it was measured against report exactly that.

  It is recorded rather than quietly dropped because the measurement is the useful part. A first cut flagged **146** sites; 133 were a `*Strong` paragraph token, which is what most in-card section headers are built from, so the trait was correct. Guarding emphasised text left **11**, of which 6 are genuine: `Text(helperText)`, `Text(subtitle)`, and four filter screens marking a "select an option" instruction as a heading. The other 5 render variables named `sectionHeader`, `header` or `title` — real headers that happen to use a body-tier font, where source cannot settle the question because whether text *looks* like a heading is visual.

  Removed on the judgement that 6 real findings across 5,981 files does not justify a permanent rule: 1.6% of that app's 373 `isHeader` usages, against 216 findings from the rule it mirrors. The instances it caught are better handled by the human pass that filed them. The font classifier it introduced stays, because `button-group-missing-container-label` now uses it to decide whether a group label looks like a label.

- **`label-in-name` reads a visible label that sits beside the control, not only the control's own argument.** A `TextField` carrying `.accessibilityLabel("Enter address")` under a visible `Text("Searching near")` fails 2.5.3 as plainly as a mislabelled Button — a Voice Control user says what they see and nothing happens — and the rule's existing path only looked at a control's own text.

  Deliberately narrow, because deciding which nearby `Text` is a control's label is a guess and the wrong guess means flagging correct code: the `Text` must be the immediately preceding sibling in the same container, both strings must be *known* (a literal, or a localised constant this run resolved, so nothing is inferred from an identifier's name), and a container that groups its children is skipped since the label then belongs to the group.

  On the app it was measured against: **0 findings and 0 false positives**. The guards hold, and unit tests cover the exact reported shape — but that app's screen does not present it in a form this can resolve.

- **Not built: focus management around `Picker` and `Menu` dismissal.** These are views rather than modifiers, so `sheet-focus-return` cannot reach them, and one defect in the measured backlog reports exactly that. Counting first: 55 files in that app contain a `Picker` or `Menu` and only 11 have any focus state, so a rule requiring it would flag roughly **44 sites to catch 1 defect**. Left unwritten on purpose, and recorded here so the next person does not have to redo the count.

- **Localised strings resolve to their text** (new `StringCatalogIndex`). Rules that judge wording compare against the literal in the source, so a localised app defeats them completely: every label is `Button(Localized.learnMore)` and the only `"Learn more"` literals are test fixtures. Two hops are now joined in the cross-file pre-pass — constant to key from `static let learnMore = Localized.string(from: "x.y")`, then key to English value from `.xcstrings` catalogues and legacy `.strings` tables — and exposed to rules as one flat map. `generic-link-text` uses it; the same map is there for duplicate labels, label-in-name and heading wording.

  Both sides accumulate across directories, because the constants and the catalogue that defines their keys are normally in different packages. Untranslated keys fall back to the key itself, which is how Xcode treats them.

  **Proven end-to-end on a fixture, and it finds nothing on the app it was built for.** 162 of that app's 206 `Button(Localized.X)` sites resolve to a catalogue value and **none of them is generic text**: the generic labels exist, but they travel through view models and configuration objects, so the label is never at the button's call site. The blocker on those defects was never localisation — it is the same indirection that makes `duplicate-button-label` silent, and resolving strings does not reach it. An earlier changelog entry and page revision said string resolution was the blocker on three defects. That was wrong.

- **`sheet-focus-return` follows focus restored inside a helper.** An alert's Cancel action calling `restoreFocus()`, where that method assigns the focus variable, now counts as restoring focus — on both the content path and `onDismiss`. One level deep by design: a helper that assigns counts, a helper that calls another helper does not, since going deeper means resolving a call graph for a check whose purpose is a cheap source read.

  **No change on the measured app, and the reason corrects something said twice before.** The finding cited as this rule's clearest false positive, `IDCardView.swift:45`, does not restore focus in a helper at all: the helper calls `faqFocusTrigger.restore()`, which sends on a Combine `PassthroughSubject` that a subscriber in another view turns into a focus assignment. No static rule can follow that and none should try. So that finding is **not a provable false positive** — it is unverifiable from source, and the rule reporting it is defensible.

- **`generic-link-text` covers Buttons, not only Links**, and knows a few more phrases (`more options`, `find out more`, `show more`, `more info`). "Learn more" fails the same way whichever role it has, and the defect is usually written as that phrase repeated down a page of cards where the destination differs every time and the name never does. The message names the role and, for a button, suggests either descriptive text or an `.accessibilityLabel`.

  **It finds nothing on the app measured here, and the reason is worth recording.** The rule compares the label's *literal* text, and a fully localised codebase has no literal text: every instance is `Button(Localized.learnMore)`, and the only `"Learn more"` string literals in that repository are in test fixtures. Verified the rule itself works by running it on a literal.

  Reaching those defects needs a second kind of resolution: `Localized.learnMore` to `Localized.string("some.key")` to the English value in a string catalogue — and that app has `.xcstrings` files spread across many packages plus legacy `.strings` for its UIKit layer. That is a new capability rather than a rule tweak, and it would pay off across several rules at once (generic text, duplicate labels, label-in-name, heading wording). Not attempted here.

- **`button-group-missing-container-label` now matches how a checkbox section is actually written.** Three changes, each forced by the defect it was meant to catch still not reporting after the previous one:

  A **`ForEach` of controls counts as a group.** Source holds one control and the runtime count is whatever the data says, so requiring two controls missed every generated list — which is how such a list is always written.

  A **label inside the container counts**, not only one before it. The rule looked for a `Text` sibling preceding the stack, but a checkbox section usually holds its header and its `ForEach` of controls in the same `VStack`. Added with a prefer-innermost guard: when a nested stack wraps the controls, that stack is the group and the card around it stays quiet, otherwise the same defect files twice. Three existing tests caught that before it shipped.

  The inside-container label **has to look like a label** — a heading tier, or body text given emphasis through the token, `.bold()` or a heavy `.fontWeight`. Without that, plain helper text above a control counted as the group's name; sampling the findings showed it was the weaker half of them, and the guard removed 7 of 39.

  Net +16 on the measured app, and `RefillSelectionsView.swift:84` — the `VStack` holding a group header and its checkbox `ForEach` — is now reported, which is the defect the Toggle work was for. It was not covered by the first two attempts.

- **`sheet-focus-return` covers `.contextMenu`.** A context menu closing is the same focus problem as a dialog closing and testers report it as often — pick an item and VoiceOver focus jumps to the top of the screen instead of the control that opened the menu. Required adding `contextMenu` to `ModifierCollector`'s tracked list as well as the rule's: the collector has its own allowlist, so widening the rule alone silently did nothing. +7 findings on the measured app.

  `Menu` and `Picker` are **views**, not modifiers, so dismissing either is still out of this rule's reach. An earlier draft of this entry claimed all three; two of the three defects are covered.

#### Fixed

- **`value-contains-role` no longer errors on the radio-button technique this repository publishes.** `RadioButtons.md` recommends `.accessibilityValue(isSelected ? "Radio button, checked" : "Radio button, unchecked")`, describing it as adding "a fake radio button trait" — and the rule reported it, because `radio button` ends in `button`. iOS has no radio trait at any level: `.isSelected` carries the state and nothing carries the role, so the value string is the only mechanism its author has. That is the ground `checkbox` was already downgraded on, and it warrants silence rather than a downgrade here, because unlike a checkbox there is no alternative trait to point at.

  `RadioButtonsView.swift` escaped only because its values are written as ternaries the rule did not resolve — so the repository's own examples looked clean while anyone following the documentation with a plain literal got an error. Matched as a phrase before the word scan, so the longer phrase always wins.

- **`value-contains-role` reads every branch of a conditional value.** It resolved a plain string literal and gave up on anything else, which silently excluded `isOn ? "Switch, on" : "Switch, off"` — the common way to write a state value at all, and the shape the rule most needs to see. Every branch is a value the user can hear, so all are scanned and the first offending one reports.

  The first attempt at this still reported nothing: without an `OperatorTable`, SwiftSyntax parses `a ? b : c` **unfolded**, as a `SequenceExpr` holding an `UnresolvedTernaryExpr`, not as the `TernaryExpr` the code was matching. Both spellings are handled now, recursively, along with `Text(…)` wrappers and single-element parens.

  A conditional reports **without** an autofix. The word occurs in more than one branch, and the existing whole-call replacement is built from one branch's text, so applying it would corrupt the others — `--fix` would have written broken source. Covered by a test asserting the fix is nil.

- **The Homebrew formula pinned a tag that has never existed.** `tag: "a11y-check-v0.2.0"` — this repository's tags are bare semver, `0.3.0` through `0.7.0`, with no `a11y-check-v` prefix. So the stable spec could not resolve and every install silently fell through to `--HEAD`, which is why a machine here was running `HEAD-64f9e3b` rather than a release. `revision:` was the literal string `"HEAD"` as well, where Homebrew wants a 40-character commit SHA.

  Now pinned to `0.7.0` at `cccad9db`. Worth recording how that SHA is obtained: these are **annotated** tags, so `git rev-parse 0.7.0` returns the tag *object* (`582175c0…`), not the commit, and Homebrew rejects it. The first attempt at this fix used exactly that wrong value. `git rev-parse '0.7.0^{commit}'` is the form that works, and the formula says so.

- **`--version` no longer names a commit the binary was not built from.** `BuildInfo.swift` is a tracked file, not a build product — SwiftPM prebuild plugins run sandboxed and cannot shell out to `git`, so nothing stamps it automatically and the committed value was whatever someone last generated by hand. It read `64f9e3b` while `main` had moved two commits past it, so a freshly built binary reported a commit that predated its own contents.

  That is not cosmetic. `Examples/XcodeAuditProject` prints `--version` beside its results specifically so a reader can tell whether an audit ran on a current binary — the entry below records a project that vendored a months-old build for weeks, where one rule reported 133 findings against the current version's 1. A stamp that silently lies defeats the check it exists to support.

  The script now reports only what it knows: `2192779` for a clean tree, `2192779-dirty` when the tree is modified, `dev` with no git, and the committed placeholder is **`unreleased`** rather than a hash. A hash cannot be truthful before the commit containing it exists, so hand-stamping one always names the previous commit — which is the same small lie in a new place. The Homebrew formula now runs the script in its install block, so a release build carries a real hash while a source build that skips it says `unreleased`. The README's "optional" framing, which is what let this drift, now says it is required before tagging.

- **A typo in `.a11ycheck.yml` no longer passes for a working config.** Keys the parser does not recognise were silently ignored, so a misspelling was indistinguishable from a correct file — and the usual direction of that mistake makes a CI gate *stricter* than intended, with nothing on stdout to say so.

  Found while writing a config by hand for a real adoption. `heading_font_deny` was put at the top level instead of under `options:`, and the gate it was meant to relax stayed strict; the finding count did not move and there was no indication why. A deliberately broken config written afterwards had four separate mistakes — that misplaced key, `excluded_paths` for `exclude_paths`, `options.heading_fontz`, and `options.min_touch_targett` — and a11y-check reported **none** of them and exited 0.

  Unrecognised keys and keys at the wrong nesting level are now reported on stderr, so machine-readable output on stdout stays clean:

  ```
  warning: .a11ycheck.yml: Unknown top-level key `excluded_paths` was ignored. Did you mean `exclude_paths`?
  warning: .a11ycheck.yml: `heading_font_deny` is a rule option and was ignored at the top level. Move it under `options:`.
  warning: .a11ycheck.yml: Unknown option `options.heading_fontz` was ignored. Did you mean `heading_fonts`?
  ```

  The nesting case is reported separately from an unknown key because the fix differs: one says where to move the key, the other offers a "did you mean" when exactly one recognised key is within two edits. Two candidates at the same distance produces no suggestion, because that is a guess rather than a correction. Reported rather than thrown — a bad key should not stop a scan, it should just stop being invisible.

- **Exit codes documented.** `0` nothing found, `1` findings found, `2` could not run. `1` is a result, not an error, and this was not written down anywhere: a CI integration that branches on the status instead of parsing the output fails every pull request with a single `info` finding. The README now also notes that `set -e` will exit on the first finding unless the call is guarded.

- **Apache licence headers added to the 10 rule files that lacked them** (`ButtonRules`, `DarkModeRules`, `FixedHeightTextRule`, `GestureAlternativeRules`, `InputPurposeRule`, `LabelInNameRules`, `LinkRules`, `TimingRules`, `ToggleRules`, `TouchTargetRules`). `CLAUDE.md` requires one on every file as a condition of the Apache 2.0 licence; a third of the rule directory was missing it. Years taken from each file's first commit.


- **Reverted: `display` is back in `heading-trait-missing`'s name fragments.** It was removed earlier the same day on the reasoning that a display tier is a separate category from a heading tier. The reasoning was sound and the conclusion was wrong.

  Two unrelated things are spelled `display`: a **type-scale tier** (oversized numerals and hero figures — Pulse runs `heading*` at 16–36pt weight 500–600 against `display*` at 32–56pt weight 400) and a **typeface** (`SF Pro Display`, companion to `SF Pro Text`, so `sfProDisplayMedium` carries no tier information). The removal was argued from the first and silenced the second.

  The defect backlog settled it. Of the 5 findings the removal dropped, **2 were ticketed heading defects** whose fix PR adds `.accessibilityAddTraits(.isHeader)` to exactly the reported line — `Text(storeInfo.address.fullAddress)` at `.sfProDisplayMedium`, because in a store card the address *is* the card's heading, and a filter category label at `.sfProDisplayLarge`. The earlier note cited "a street address at 14pt" as self-evidently not a heading. It was the heading, and 14pt was a red herring.

  The correct scope for this is per repository, not global, because the same word means a heading tier in one app and a typeface in another. A design system whose display tier really is a numeral scale uses the key that already exists for it: `heading_font_deny: [displayXS, displayS, displayM, displayL]`.

  Lesson recorded because it is the second time it has bitten on this rule: a font's *size* is not evidence about whether its text is a heading. 14pt was dismissed as too small and 32pt accepted as too large, and both calls were made without checking what the text was for.


- **`picker-missing-label` no longer reports a `Picker` labelled through a `label:` closure.** The rule looked for a label in three places — the leading argument, `.accessibilityLabel`, and an enclosing `Menu` — and not in the fourth: `Picker(selection:content:label:)`, which supplies the label as a view builder.

  ```swift
  Picker(selection: $selectedQuestion) {
      ForEach(questions, id: \.self) { Text($0) }
  } label: {
      Text(selectedQuestion)   // ← the label, previously invisible to the rule
  }
  ```

  That control is named, and the rule said "Picker has no visible label (WCAG 3.3.2) and no accessible name (WCAG 4.1.2)" at **critical**. It was the rule's *only* finding across the retail app, so its precision there was zero.

  Both spellings are now read: the multiple-trailing-closure form and the explicit `label: { … }` argument. Emptiness is judged on the closure body, so `label: { EmptyView() }` counts as present — an unreadable label is not evidence of an absent one, the same principle that fixed `hasNonEmptyLeadingLabelArgument` — and only a closure with no statements at all is reported.

  Checked the sibling rules for the same gap rather than assuming it was picker-only. A first pass suggested 2 of 14 `toggle-missing-label` and 4 of 29 `textfield-missing-label` findings were also affected; narrowing the search window showed every one of those `label:` closures belonged to a neighbouring `Button`, not the control being reported. `Toggle(isOn:) { Text(…) }` passes its label as the *primary* trailing closure and was already handled. No sibling change was needed.

  A label closure establishes the accessible name (4.1.2). It does not establish that the label is **visible** (3.3.2): `.labelsHidden()` hides it and a `.segmented` picker never renders one. That is a narrower check and is not implemented, because it has not been measured.


- **`heading-trait-missing` no longer treats a `display` font tier as a heading.** `display` was one of the name fragments the rule matched, so `.font(.displayXS)` reported a missing `.isHeader`.

  A display tier is its own category, not a heading one — oversized text for numerals, hero figures and marketing statements — and a system carrying both says so in its scale. CVS Pulse runs `heading*` at 16–36pt and weight 500–600 against `display*` at 32–56pt and weight 400: the display tiers are *larger and lighter*, which is not how that system styles a heading. Material 3 draws the same line between `Display` and `Headline`. The finding that surfaced this is the shape of the error — `displayXS` is 32pt, not extra-small, and it renders a clinic wait time as digits beside "min" at `paragraphL`. A number, not a heading of anything.

  `display` is also a **typeface** name, which is the worse half. `SF Pro Display` is the companion face to `SF Pro Text`, so a token called `sfProDisplayMedium` says nothing about tier — and in the app measured here that ramp runs 12pt to 22pt with `Medium` at **14pt**. The rule was reading a face name as a semantic tier and calling body text a heading.

  Measured both before and after rather than reasoned about: the fragment produced **5** findings on the retail app and **all 5 were false positives** — the one display tier above, plus four `sfProDisplay*` matches at 14–22pt including a street address and a bold 14pt label. 105 findings to 100, no real heading lost. A system that genuinely uses its display tier for page headings can opt back in with `heading_fonts: [displayXS]`.

  The test asserting `.themeDisplayXL` *is* a heading font was mine and was never grounded in a real design system — no `themeDisplay*` token exists in the app it was written against. Moved to the ignore list alongside `.displayXS`.


- **`textfield-missing-label` understated the placeholder-only case.** It cited WCAG 3.3.2 alone and described only the *visible* label disappearing. Device testing settled what the message was guessing at: once a value is entered, **VoiceOver never speaks the placeholder again**, so the field also loses its accessible name — 4.1.2, not just 3.3.2. A populated field announces only its value, and "120, text field" does not say whether it is systolic or diastolic. The criteria list and the message now say so.

  The rule doc also now records why this stays `critical` for both variants rather than treating placeholder-only as the milder one. It is arguably the nastier of the two: an empty title fails loudly the first time anyone swipes through a screen, whereas a placeholder-only field **passes** a VoiceOver pass over an empty form and fails only after data entry — which is not how most manual checks are run. On one real app the split was 20 empty-title to 7 placeholder-only, and the 7 would have been the ones to survive an audit.

- **`ModifierCollector` could not be taught new modifier names.** It filtered against a fixed `trackedModifiers` set, so a custom typography modifier was never collected at all — no amount of rule-level configuration could have reached it. The extra names now thread through `ViewHierarchyVisitor`, which already carried `viewAliases` for the same reason.

- **`small-touch-target` no longer claims a conformance failure it cannot establish.** The message read "Touch target 16x16pt is below the 24x24pt minimum (WCAG 2.5.8)", stated flatly. But 2.5.8 carries five exceptions and source settles none of them — most importantly **Spacing**, under which an undersized target conforms if no other target falls inside a 24pt circle centred on it. That depends on sibling positions at runtime, which stack spacing, Dynamic Type and device width all move, so a 16pt control can be perfectly conforming and the rule was calling it a failure.

  The finding still reports — staying silent unless every exception is excluded would mean never reporting an undersized target at all, since none are decidable here. What changed is that it now says the target is *smaller than* the minimum, names what would have to be true for it to pass, and gives the suppression directive for when it does. The rule's doc comment records all five exceptions.

  Also corrected: the rule's own `description` claimed "Padding and spacing count toward the target size" while the implementation only ever read padding.

- **`tap-gesture-missing-button-trait` no longer reports two patterns that already announce a role.** The rule read only the gesture's own modifier chain, so a trait anywhere else was invisible to it. Both false positives were the techniques app's own *good* examples, and SwiftLint's `accessibility_trait_for_button` flags neither — a useful oracle, since it is the rule this one is modelled on.

  - **A trait on an enclosing container.** An accessibility modifier on a container applies to the element that container produces, whether `.accessibilityElement(children: .combine)` collapses the subtree into one element or the trait propagates down to its children. Either way it reaches the tapped element, so a card whose `VStack` carries `.accessibilityAddTraits(.isButton)` was being reported as announcing nothing. The walk stops at `sheet`, `fullScreenCover`, `popover`, `alert`, `confirmationDialog` and `contextMenu`: a trait on the presenting view says nothing about a tap inside the screen it presents, and crediting it would hide a real finding.

  - **A tap inside a native control's style conformance.** `makeBody(configuration:)` on a `DisclosureGroupStyle`, `ButtonStyle`, `PrimitiveButtonStyle`, `ToggleStyle` or `MenuStyle` decorates a control that already carries the role *and* the state — a `DisclosureGroup` announces "Collapsed, Double-tap to expand", a `Toggle` announces its on/off value. The tap there is wiring the style back to `configuration`, not creating an unannounced control, and adding `.isButton` would talk over semantics the framework supplies. SwiftLint reaches the same outcome by construction: it only inspects `body` on a `View`, so a style conformance is outside its scope.

  −2 findings on the measured app, both verified by hand: `AccordionsView`'s "Good Example `DisclosureGroupStyle`" and the `CheckboxToggleStyle` behind "Good Example Single Checkbox" and "Good Example Checkbox Group". The intentional bad examples in `SwiftLintView` and `CardsView` still report, as does a plain `Text` with a bare `.onTapGesture`. The exemption is scoped to style conformances rather than to any `makeBody`, so a plain type that happens to define one still has to announce its own role.

- **`fixed-font-size` no longer flags the correct fix.** The rule matched `.system(size:` on the argument text and never resolved what the size was, so a `@ScaledMetric`-driven size — the sanctioned way to get a custom size that tracks Dynamic Type — was reported as not scaling. That is the worst shape of false positive: it penalises the author who did the right thing, and the obvious way to silence it is to undo the fix.

  The exemption reads the *declaration*, not the name, and is scoped tightly:

  - Only an argument labelled `size:` or `ofSize:` counts, so a metric feeding some other parameter — `.font(.system(size: 17)).padding(pad)` — exempts nothing.
  - It is per size argument, not per file: a literal is still reported when another property in the same view is scaled.
  - Nested calls are searched, because the UIFont spelling buries the size one level down in `Font(UIFont.systemFont(ofSize:))`, and the whole argument expression is searched, so `size: iconSize * 1.5` and `size: self.iconSize` both resolve.
  - `relativeTo:` is optional on `@ScaledMetric` — without it the metric is relative to `.body` — so its absence is not treated as evidence the value is fixed.

  Zero change on the measured app, which has two `.system(size:)` calls and no `@ScaledMetric` behind either: the one finding is a genuine defect, a map pin whose `textSize` returns hardcoded `13`/`16`/`20`/`24`. The rule would have bitten the first person to fix one properly.

  Worth stating what this does **not** do, since the two get conflated: a `// swiftlint:disable:this no_swiftui_font` directive is **not** honoured as a suppression for `fixed-font-size`, and should not be. `no_swiftui_font` is a design-system rule — disabling it claims design approval to use a system font — while `fixed-font-size` is a WCAG 1.4.4 claim about scaling. Neither implies the other, so inheriting the directive would let a design waiver silently clear an accessibility finding. The two mappings in `InlineSuppressionFilter` are honoured because they are genuine 1:1 equivalences; this one is an overlap.

  Added `ScaledMetricCollector`, in the same shape as `FontConstantCollector`.

- **`animation-missing-reduce-motion` now reports the motion 2.2.2 actually reaches, and found the defects it had been hiding.** It reported every `withAnimation` in a file. Measured by classifying all 73 findings on the flagship app by hand: **4 actionable, ~5% precise.** The other 69 were brief user-initiated transitions — 13 `proxy.scrollTo`, 17 selection toggles, 8 load-state swaps, 5 pager moves, 2 press highlights, 2 keyboard, and data-arrival assignments. 2.2.2 needs motion that starts automatically *and* lasts over five seconds, so none of them fail it; user-initiated motion is 2.3.3, which is AAA and not what the rule cited.

  `withAnimation` is imperative — called from inside an action closure — so it is user-initiated almost by construction, which makes its presence close to the worst available signal.

  **The volume was also hiding real defects.** The `.animation()` branch asked `ModifierCollector` for a modifier that was not in its tracked set, so `modifiers(named: "animation")` always returned empty and that half of the rule could never emit. Every one of the 73 findings came from the `withAnimation` visitor. Meanwhile three indefinitely-running animations went unreported — `ProgressActivityIndicatorView`, `ProgressSpinner` and the `ChatTextFieldView` recording pulse — none of which mention `reduceMotion`, so the whole-file escape was not what hid them. The rule had no test coverage at all, which is how a dead branch survived.

  Narrowed to two signals, both decidable from source:

  - **Endless repetition** — `repeatForever`, or `repeatCount:` with an infinity. Resolved through a file-local constant, because a spinner usually names its animation.
  - **Auto-started and long** — a `withAnimation` inside `onAppear` or `task` whose `duration:` resolves past five seconds, following an identifier through a `let` or an init-parameter default. The two real cases needed this: `20.0` from a stored property and `8.0` from an init default.

  73 → 6 findings on the measured app, every one verified by hand, and the three previous misses are now among them. Both ends moved: the 69 false positives are gone and recall went up. Still a warning, so the error gate is unchanged — but at 6-for-6 it is now worth a `severity_overrides` entry if you want it blocking.

  Stated limits, both of which under-report rather than invent: an animation re-triggered by a repeating `Timer` is endless in effect but is not traced (the one real instance is reported anyway, by the duration signal, because the animation it starts runs for twenty seconds), and the auto-start signal is not applied to `.animation()`, whose trigger is a state change rather than a lexical position.

  Also corrected: the rule's `description` advised `.animation(.default, value:)` as something "which automatically respects the setting". SwiftUI does not disable `.animation()` under Reduce Motion — the check has to be explicit, and the rule was recommending a non-fix.

  Added `InfiniteAnimationCollector` and `NumericConstantCollector`, both in the same shape as `FontConstantCollector`, and `animation` to `ModifierCollector`'s tracked set.

- **`sheet-focus-return` gives a `ViewModifier` advice it can act on.** 20 of the 116 findings on the flagship app are alerts declared inside a `ViewModifier` — `ExternalLinkAlert`, `LeavingAetnaAlertModifier`, `ExternalAppSSOModifier` and friends. The defect is real in all of them, but the advice was not: a `ViewModifier` attaches its alert to content it does not own, so the control that opened the alert is in the *caller*. Declaring an `@AccessibilityFocusState` inside the modifier gives it nothing to focus — the property would sit unused and the defect would survive the "fix". Those findings now say so and ask for the caller's focus binding instead. Detected from the `ViewModifier` conformance, not from the type's name.

  No change to the finding count; this is about the fix being the right fix. The rule measured **~98% actionable (114 of 116)** on a full hand classification of all 116, which is why it ships as an error — the prior note had it at ~96%.

  The one false-positive mode left is recorded in the rule's doc comment rather than guessed at: focus restored through a Combine indirection, where a helper in the dismiss path calls `restore()` on a trigger that sends on a `PassthroughSubject` and the `.onReceive` that assigns the focus state lives in whichever view received the trigger through the environment. Focus does return; nothing in the file says so. 2 of 116, both in `IDCardView`, and following it means reading another file — so it stays an inline suppression rather than a rule change.

- **`missing-navigation-title` stops asking a navigation host to name a screen it does not own.** A `NavigationStack` is often a host, not a screen, and then the title is not its to set. Measured by classifying all 35 findings on the flagship app: **13 were false positives, ~63% precise.** Three shapes, each read from a declaration rather than from a name:

  - **The content titles itself.** `NavigationStack { IDCardView() }`, where `IDCardView` sets `.navigationTitle(viewModel.idCardTitle)` on its own root in another file. The screen announces correctly; only the host's file looks silent. 9 findings. Fixed with a `selfTitledViews` cross-file index — the mirror of the `externallyTitledViews` index that already existed for the opposite fact.
  - **The content is injected.** `let content: Content` filled by a `@ViewBuilder` init, as in `Nav.Coordinator`. Whatever is handed in carries the title, and the coordinator is reused by every screen in the app. Detected as a stored property with no initialiser and no accessor.
  - **The content is `self`.** A `View` extension helper such as `embeddedInNavigationStack()`. The caller is the screen.

  A local computed property is now followed one level too, so `NavigationStack { mainView }` is judged on `mainView`'s body rather than on the fact that the closure is a single identifier.

  35 → 18 findings. Every one of the 17 removed was verified by hand to be titled elsewhere, and four of them were cases this author had first classified as genuine — the index turned out to be more accurate than the greps used to check it. The 18 that remain are real: five `NavigationStack { OTPVerificationView() }` hosts where the child only sets `navigationBarTitleDisplayMode`, six with inline content and no title anywhere, and three screen-level `ScrollView` views.

  `navigationBarTitleDisplayMode` still does not count as a title on any of the new paths, which is what keeps those five reporting.

- **`image-missing-label` no longer asks for a change that would not compile.** An `Image` produced as a *value* is already exempt — the guard exists for `func image(for:) -> Image` and `extension Image` — but it compared the declared type to the exact string `"Image"`, so every optional spelling slipped past it. One model property, `var swiftUIImage: Image? { switch icon { case "hospital-icon": return Image(illustration: .hospital) … } }`, was reported **nine times in one file**, and the advice could not be followed at all: `.accessibilityLabel` is declared on `View` and returns `some View`, so adding it inside a property typed `Image?` is a type error. The label belongs to whoever renders the value — the same illustration is meaningful on one screen and decorative on another.

  `Image?`, `Image!`, `Optional<Image>` and `SwiftUI.Image` are now all recognised. 26 → 17 findings on the flagship app, and SwiftLint's `accessibility_label_for_image` agrees: it reports nothing in that file either.

  Left deliberately unchanged, and now stated in the code: a member of `extension Image` that returns `some View` is still reported. The narrower declaration wins over the enclosing extension, because such a member *is* a view and can carry a label.

- **`sort-priority-overused` is an advisory, and now says so.** Measured on the flagship app: 38 findings across 10 files, **none of them a defect.** The values were coherent deliberate orderings — `4 5 3 2 1`, `10 50 40 30` — and one file manages reading order through a named enum (`AccessibilitySortPriority.header`, `.step1Card`, `.submitButton`), which is the practice the rule was telling the author to go and review.

  There is no decidable defect to narrow to, so the severity moved rather than the detection. Whether an overridden order is *correct* depends on what the author means by the visual order, and a deliberate override is the author stating that source order is not the meaningful order — 1.3.2 is about meaning, and source cannot settle it. A lone priority among siblings is not a no-op either, since the others default to 0 and it still moves that element first, so "this call cannot have an effect" is not available as a check. A negative value *is* decidable, and `sort-priority-negative` already reports it.

  Now `.info`/`minor` instead of `.warning`/`moderate`, renamed to "Accessibility Sort Priority (Advisory)", with a message that says no code change is implied. Xcode renders it as a note, so 38 findings left the warning count without anything being hidden.

- **The two picker rules stop reporting one defect twice, and stop asking a menu's picker to name itself.** Measured across all 24 picker findings on the flagship app.

  - **`picker-style-missing-accessibility` was pure duplication.** All **8** of its findings sat at the exact same file and line as a `picker-missing-label` finding — zero unique. Both fire on `Picker("", selection:) … .pickerStyle(.segmented)`, so one `Picker("")` produced two *critical* errors on one line. It now defers when there is no visible label at all: that is the other rule's finding, and it says the more useful thing. What remains is this rule's actual subject — a picker that *has* a visible label which the wheel or segmented style then suppresses. 8 → 0 on this app, with the independent case still covered by tests.
  - **`picker-missing-label` credited a menu's label.** `Menu { Picker("", selection:).pickerStyle(.inline) } label: { Text("Member") }` is how a dropdown is built: the menu names the control and the picker supplies the options. The picker's empty label is never rendered or announced, so asking for one reported a correctly-named dropdown as nameless. 5 of 16. The menu's `label:` closure is deliberately not matched — a picker written there really would be the visible name.

  24 → 11 findings, all errors.

- **`button-used-as-link` stops advising a swap that SwiftUI would throw away, and names the right fix when a Link cannot run the action.** Measured across all 16 findings on the flagship app: **~56% actionable (9 of 16)**, now 9 findings with the advice split by what is actually possible.

  - **An alert's buttons cannot be anything else.** Apple documents that the system ignores any view in an `actions` closure that is not a button, so a `Link` written there is silently dropped and the alert loses its action. **7 of 16** were this shape — an "OK" or "Continue" that opens a privacy statement or an app-store page once the user confirms. With no available fix there is no finding. Both alert spellings are matched, including the two-closure `… } message: { … }` form, which writes `actions:` as a labelled argument rather than the trailing closure and was missed by the first attempt at this check.
  - **A `Link` is a destination, not an action — it runs no code.** When the action also tracks analytics, invokes a callback, clears the state that presented it, or passes a completion handler for an "could not open" fallback, swapping the view type would drop that work. The defect is unchanged — VoiceOver says "Button" where it should say "Link" — so the finding stands and now asks for `.accessibilityAddTraits(.isLink)` on the Button instead. Deriving the URL first does not count as extra work: a `let`, a `guard let` and the `URL(string:)` that builds it are plumbing the Link form absorbs.

  16 → 9 findings. The residual is an alert button reached through a computed property — `.alert { cancelButton; confirmButton }` — which the lexical check cannot see; the effects check catches most of them because an alert button almost always clears its presenting state alongside the open, but one in `ExternalLinkAlert` delegates to a local `func openURL()` and still reports. Documented rather than guessed at.

#### Measured, no change

- **`textfield-missing-label` measured at ~82% actionable (9 of 11)** and left alone. The one mode is a wrapper that builds its field in a separate computed property and applies the label to the composed view, so the field's own chain reads as bare — 2 findings. Crediting it requires the label to be applied to a chain referencing *that property*, and every looser proxy fails: an `.accessibilityLabel` anywhere in the file, or anywhere in the same type, each silence three genuine findings in one screen whose labels sit on unrelated favourite buttons. A false negative here ships a genuinely unnamed text input, so the mode is documented in the rule and suppressed inline rather than guessed at.

- **`button-group-missing-container-label` deprioritised, not measured.** All 25 findings are warnings, and the CI gate is error-only, so they do not block. Recorded here so the next pass knows it is still open.

- **`missing-accessibility-grouping` was already right.** 30 findings, all already emitted at `.info` and rendered as Xcode notes, so none of them were in the gate to begin with. The rule also already guards the cases that would make it noisy — it skips containers that carry `accessibilityElement`, anything inside a `label:` closure, containers holding interactive children or a `Label`, and anything larger than three children. No change made.

- **`heading-trait-missing` re-measured at ~96% actionable (188 of 195)** against the current rule, by classifying every finding rather than sampling. That corroborates the `severity_overrides: heading-trait-missing: error` already in the flagship's config, and no rule change was warranted.

  The FP taxonomy that earlier work had recorded is mostly gone — label consumers, preview scaffolding, long paragraphs, a trait on an ancestor and `children: .combine` containers are all handled now. Two modes that looked like candidates turned out not to be: text inside a `Section`/`List` `header:` closure is a true positive, since this project's own `Documentation/Menus.md` lists a section header without a heading trait as a defect, and a custom `ToolbarItem(placement: .principal)` is the screen title, which should be a heading.

  What remains is 7 findings where a currency amount or a count is styled with a heading token — `memberPay.currencyRepresentation` in `.themeHeadingXXXL`, say. Those are values, not structure, and marking them would put numbers in the heading rotor. Deliberately not fixed: the only available signal is the identifier's name, and guessing from names is the error the `titleFont` work already corrected once — `Localized.amountOverviewTitle` is a heading despite matching every "looks like a value" pattern.

#### Added

- **Every run reports what inline directives removed.** Suppression was silent, so a quieter report was indistinguishable from a cleaner codebase — and with SwiftLint directives now honoured, the directive a reader is least likely to have in mind is the one written for another tool. The count is broken out by origin for that reason:

  ```
  note: suppressed 16 findings by inline directives (16 from SwiftLint comments)
  ```

  Written to stderr as a `note:`, not through the error path: this is informational, and a stderr line beginning `error:` is both misleading in CI logs and liable to be read as a diagnostic by Xcode under `--format xcode`. JSON and SARIF payloads on stdout are unaffected. Consistent with the baseline filter, which already reported its own suppression count.

- **`// a11y-check:disable-file <rules>` suppresses rules for a whole file.** Suppression was line-scoped only, so the choice for a file with several findings of one rule was a comment per finding, or a configuration hammer: `disabled_rules` turns a rule off across the repo, `exclude_paths` turns *every* rule off for the path. Neither expresses "this rule, this file" — which is what generated code, a vendored sample, or a debug file that `*Debug*` does not match by name actually needs.

  Position-independent by design: the directive says "file", so it reads the same wherever it sits rather than depending on being above the code it covers. Takes a comma-separated list; the bare form suppresses every rule in the file and should be rare. Five tests, one of them pinning that it is not mistaken for the line-scoped form.

- **An equivalent SwiftLint directive is honoured as a suppression.** SwiftLint ships exactly two accessibility rules and both have an exact counterpart here: `accessibility_label_for_image` → `image-missing-label`, `accessibility_trait_for_button` → `tap-gesture-missing-button-trait`. An author who wrote `// swiftlint:disable:next accessibility_label_for_image` has already declared that the image is intentionally unlabelled, in the vocabulary of the linter their project had at the time — one real app carried 25 such declarations, every one of them ignored, with this tool asking for the same statement again in its own syntax. The declaration is in the code; it is now read.

  A directive naming an unrelated SwiftLint rule suppresses nothing, which a test pins. The line-scoped forms `:next`, `:this` and `:previous` are honoured; the region form (`disable` … `enable`) deliberately is not, because it can silence a whole file and inheriting that silently would blind this tool across code nobody meant to exempt.

  **A closed region is honoured; an unclosed one is not.** The region form (`disable` … `enable`) was initially declined on the grounds that it can silence a whole file. That is true of an *unclosed* region and false of every real one examined: three regions in one app each wrapped a single function in 8 to 17 lines and closed properly, which is the same quality of declared intent as the `:next` form the tool already honoured. So a closed region now suppresses within its bounds, an unclosed `disable` does not, and code after the `enable` reports normally — all three pinned by tests. `a11y-check:disable-file` is the explicit way to say "this whole file".

  **A line-scoped directive covers the whole statement, not one line.** SwiftLint reports `accessibility_trait_for_button` at the view; this tool reports it at the `.onTapGesture` several lines further down the same chain. Matching the single targeted line therefore honoured none of the real trait directives in one app — 7 findings carried one, at gaps of 3 to 9 lines — so the suppression now spans the statement beginning at the targeted line. The innermost statement wins, so a directive before a nested view cannot silence the surrounding body, and a sibling statement still reports; both are pinned by tests.

  On the app used for measurement this cleared 6 findings, including the one that prompted it: an illustration wrapper whose comment read "Decorative by design — hidden from accessibility via `.accessibilityHidden(true)` below", the hiding applied to a local binding one line further down than the rule could see.

- **Preview code is filtered tool-wide.** Preview scaffolding never ships, so no user can meet an accessibility defect in it and a finding there is not something anyone can act on. This had been decided rule by rule: `heading-trait-missing`, `missing-navigation-title`, `button-label-contains-role`, `duplicate-button-label`, `image-missing-label` and `zstack-order-confusing` each grew their own preview handling, in six different shapes, and a seventh was on its way. A single `PreviewCodeFilter` now drops diagnostics falling inside preview declarations, as a post-pass beside the existing inline-suppression filter — less code than the six, and predictable across all 45 rules.

  Three forms are recognised: the `#Preview` macro in both its declaration and expression spellings, a `PreviewProvider` conformer, and the conventional `*_Previews` suffix. Detection stays structural: a shipping `View` merely *called* `PreviewCardView` is real UI and its findings are kept, which a test pins.

  This settles the open question recorded under Known limits, where suppressing preview code for one rule alone was judged inconsistent. On the app used for measurement it removed 8 further findings across 4 rules, bringing errors to 465.

- **`missing-navigation-title` resolves a design system's own title modifier.** A house wrapper such as `applyNavigationChrome(title:)` sets `navigationTitle` internally, so a screen chaining it is titled while never naming `navigationTitle` itself — and was reported as untitled. A new cross-file pre-pass collects functions returning a view whose body calls a title modifier, and the rule credits those names.

  Resolved from the wrapper's own body rather than from configuration: the evidence that it sets a title is the `navigationTitle` call inside it, which needs no project setup and cannot drift from the code. A function that only calls `navigationBarTitleDisplayMode` is not collected, since that sets how a title displays rather than the title.

  Matched against the chain's source text rather than through `ModifierCollector`, which gathers only a fixed allowlist of known SwiftUI modifiers — a project's own modifier is never in it, so `hasModifier` could never see one. That was the first attempt and it silently matched nothing.

- **`duplicate-button-label` treats separate `#Preview` blocks as mutually exclusive.** Each preview is rendered on its own, so two buttons in different previews are no more simultaneous than two in opposite arms of an `if` — and a button in a preview never shares a screen with a shipped one. Every node now records which preview encloses it, using "none" outside any preview, so all four combinations fall out of the existing coexistence comparison rather than needing separate preview-detection machinery: same preview reports, different previews do not, preview versus shipped does not, neither-in-a-preview reports.

  All 5 remaining findings on the app used for measurement were this shape — two `Button("Send")` in adjacent `#Preview` blocks demonstrating a style enabled and disabled, and three in a four-preview file. 5 findings to 0.

- **`button-label-contains-role` separates an authored name from visible copy.** The rule flagged both `.accessibilityLabel("Submit button")` and `Button("Primary Button")` as the same error, and advised removing the word in both cases. For the visible title that advice was wrong, and wrong in a way that pointed at another failure: **WCAG 2.5.3 Label in Name requires the accessible name to contain the visible text**, so the word cannot be dropped from the name while the button still reads "Primary Button" on screen — and this tool's own `label-in-name` rule reports exactly that. The rule contradicted itself.

  An authored `.accessibilityLabel` carrying the role stays an **error**: the author added it, VoiceOver appends the role regardless, and removing it is a safe local edit, so it keeps its autofix.

  A visible title carrying the role is now a **warning** with no autofix. The repetition is real — VoiceOver does say "Primary Button, Button" — but the fix is the on-screen copy, which is a content decision, and name and role remain programmatically determinable, so it is a quality issue rather than a conformance failure. The message now says to reword the visible text and explicitly not to strip the word from the accessible name alone.

  The rule's own description had only ever claimed to check `.accessibilityLabel()`; the visible-title branch went beyond it. On the app used for measurement, all 3 findings were visible titles in preview scaffolding: 3 errors become 3 warnings, so none of them block a gate.

- **`image-missing-label` skips an Image handed to something else.** Three shapes, all unactionable where they were reported:

  **A `Label`'s `icon:` closure.** The Label's title is already its accessible name, so the icon is decorative by construction — `Label { Text("More info") } icon: { Image("icon_info") }` announces "More info" and nothing about the glyph. The existing label-closure exemption matched `label:` only; it now matches `icon:` too, in both the trailing-closure and comma `Label(title:icon:)` spellings.

  **An Image passed where an `Image` is expected**, such as `ToolTip(image: Image("badge"), title:)`. `.accessibilityLabel` cannot be applied to an `Image` — it returns `some View` — so the author physically cannot attach a label without changing the API, and one real case carried a `// swiftlint:disable:next accessibility_label_for_image` comment saying so. The label belongs on the receiving component, which the rule already exempts via `enclosingStructHasImageProperty`; this is the symmetric case.

  **`Text(Image(...))`**, where the glyph is composed into the text run and the accessible name comes from the `Text` — also the only thing a label could attach to.

  51 findings to 34 on the app used for measurement. Every drop was hand-verified; a bare `Image` in a view hierarchy still reports, with a test pinning that boundary.

- **`small-touch-target` measures the view's own frame, and reports each position once.** Two bugs, one cause: `ModifierCollector` descends into a view's closures, so a button's frame list also held the icon inside its `label:` closure. `Image(enterpriseNamed:).frame(width: 14, height: 14)` inside a button framed at 24pt was reported as a 14pt touch target, when what the member taps is the compliant button. Collection order does not separate them — the outer `.frame(24)` is visited *before* the nested one — so the rule now keeps only frames positioned after the view's entire call, closures included, and takes the last of those.

  The same overlap reported some positions twice, once via the Button and once via the Image; diagnostics are now deduplicated by source offset.

  The rule also said it checked "images with tap gestures" but included every `Image`, so decorative icons were treated as touch targets. An image is a target only if it carries the gesture. On the app used for measurement: 15 findings to 1, every drop hand-verified as not a touch target — icons inside 24pt buttons, an `Image(decorative:)` badge, an icon already `.accessibilityHidden(true)`. The one survivor is a 16pt frame on a button's own chain.

- **`button-used-as-link` requires an actual, unconditional open.** Two false positives, both from the rule treating any URL-shaped text in an action as "this opens a URL":

  **Constructing a URL is not opening one.** `URL(string:` was a trigger pattern, and it matched a button that built a `URL` and handed it to a callback, opening nothing. Removed, along with the bare substring `safari` — `SFSafariViewController` already covers the real case, and a lowercase word that short matches identifiers and comments.

  **A conditional open cannot become a `Link`.** `Link(destination:)` takes one static destination, so a button that opens a URL on only one branch of a switch cannot be replaced by one and the rule's own advice is impossible to follow. Found on a rewards card that opens a deep link for one navigation case and presents an alert or modal for the others.

  The conditional check matches on the **callee**, not the whole call. A call's text contains its arguments, so `Task { … openURL(url) … }` matched on its own body and, sitting outside any conditional, voted the open unconditional — hiding the exact case the check exists for. That is pinned by a test.

  19 of the 21 findings on the app used for measurement were unambiguous `openURL` / `UIApplication.shared.open` calls and still report; the 2 outliers were the cases above.

- **`button-used-as-link` accepts an explicit link trait.** The rule exists so VoiceOver announces "Link" rather than "Button"; where the author had already added `.accessibilityAddTraits(.isLink)`, that is achieved, and asking them to swap the view type too is a style preference rather than an accessibility defect.

- **`tap-gesture-missing-button-trait` accepts an equivalent trait, and honours an explicit removal.** It credited only `.accessibilityAddTraits(.isButton)`, so two correct patterns were reported:

  `.accessibilityAddTraits(.isLink)` beside an external-link tap. The requirement is that a tappable element announces an *interactive role*, and for something opening a URL "Link" is the more accurate one — `.isLink` now counts.

  `.accessibilityRemoveTraits([.isButton])`, which is the author stating this is deliberately not a button: a tap that moves focus, in the case found. Demanding they add back the trait they just removed made the rule unsatisfiable, so an explicit opt-out is honoured.

  A non-interactive trait is still no substitute — a container combined into one element and announced as `.isHeader` gives a VoiceOver user no hint that it is tappable, and still reports. Three tests, one pinning that boundary. 22 findings to 18 on the app used for measurement.

- **A label argument need not be a string literal.** `picker-missing-label` and `toggle-missing-label` read the first positional argument through `firstStringArgument`, which is nil for anything that is not a literal, and treated nil as "no label". So `Toggle(additionalDetails.accidentTitle, isOn: $x)` and `Picker(viewModel.title, selection: $y)` — labelled controls, their labels visible on screen — were reported as having no visible label and no accessible name. An expression the checker cannot read is not evidence of an absent label; only an explicitly empty literal is, and that is still reported. Interpolated literals count as labels. `.labelsHidden()` still reports, because hiding the label is what removes the accessible name.

  This was the largest single false-positive source measured so far: 18 of 19 toggle findings and 13 of 31 picker findings on one real app.

- **`image-missing-label` skips an Image produced as a value.** `extension Image { init(illustration:) }` and `func image(for option: Option) -> Image` build `Image` values for a caller to place; what the image means — and therefore its label — depends on the call site, so it cannot be known at construction. The rule already had this reasoning for the injected-stored-property shape; it now covers the factory shape too. Deliberately narrow: the returning declaration must be typed `Image` exactly, so `-> some View` is still a view being rendered and stays reportable.

- **`missing-navigation-title` accepts the deprecated titling API.** The rule only looked for `navigationTitle`, so a screen titled with `.navigationBarTitle(…)` was reported as untitled. That modifier is deprecated in favour of the modern spelling, but it still sets the title and VoiceOver still announces it, so the screen *is* titled — `.navigationBarTitle(Text("Login As"))` reads out, and the finding sent a reviewer to add a title that was already there. Migrating off the deprecated API is worth doing, but it is a different rule from "this screen has no title", and conflating them points people at the wrong fix.

  The substring overlap is the whole difficulty: `navigationBarTitleDisplayMode(.inline)` contains the modifier name but only says *how* a title displays — a screen can carry it and still have no title. A plain `contains` check would mark exactly those screens clean, so the source-text path requires an opening paren, and it scans every occurrence rather than the first, since a display-mode modifier earlier in a body would otherwise mask a real title after it.

  Four tests added, two of them guarding that overlap. On the app used for measurement: 42 findings to 36, with all six drops verified by hand as screens that announce a title.

- **`duplicate-button-label` no longer reports buttons in mutually exclusive branches.** It grouped buttons by label text and flagged any group larger than one, with no reading of the surrounding control flow. `if token == nil { Button("Load Plan Groups") } else { Button("Load Plan Groups") }` renders one button, never two, so VoiceOver can never encounter the pair — and the finding sent a reviewer to disambiguate labels that already were unambiguous. Reported from a real app, in a `debugView()` that an exclude path missed because the *file* name has no "Debug" in it.

  A button is now only a duplicate of another if the two can be on screen together. Each enclosing conditional arm is recorded as it is walked, and two buttons are exclusive when they share a conditional but sit in different arms. `switch` cases are arms of one conditional in the same way, and `else if` chains compose without special handling: a node in the `else if` body records a step for the inner `if` and, because that inner `if` *is* the outer one's else-arm, another step putting it on the outer `else` side. Independent conditionals are not exclusive — `if showA { … }` beside `if showB { … }` can both be true, so both still report.

  The count in the message now names the buttons that can coexist rather than every textual occurrence, so the number is one a reviewer can verify on screen. Six tests added. On the app used for measurement: 7 findings to 5, with the two dropped being the reported false positive and no other rule's output changing.

- **`small-touch-target --fix` no longer deletes the view it is fixing.** The replacement targeted `frameMod.callExpr`, but a chained modifier's `callExpr` spans the *whole* expression including its base — so `Button("x") { }.frame(width: 20, height: 20)` was replaced wholesale by `.frame(width: 24, height: 24)` and the file stopped compiling. A new `makeModifierReplacementFix` replaces only the range from the modifier's `.` through its closing paren. It returns no fix when the modifier is not a member access, since without a `.` there is no modifier-sized range and no fix is safer than a guessed one. The 24pt value was always correct: WCAG 2.5.8 Level AA is 24×24, and Apple's 44×44 HIG recommendation is a separate, stricter guideline.

- **`missing-navigation-title` no longer offers an autofix.** It inserted a literal `.navigationTitle("Page Title")`, which compiled, shipped "Page Title" to users as the real screen title and VoiceOver announcement, and then left the rule reporting the file as *clean* — a user-visible regression that hid itself from the very check meant to catch it. A page title is content, so it now reports and suggests without writing, which is how the label rules already behave. The suggestion says `.navigationTitle("<this screen's name>")` rather than naming a literal anyone might paste.

- **A missing path now fails the run instead of scoring A+ and exiting 0.** `Path not found` was written to stderr and the path skipped, so a run whose paths were all mistyped analysed nothing, reported a perfect score and exited 0 — a CI gate pointed at a renamed directory passed silently, which is the worst available failure mode for a gate. The run now reports how many paths could not be read and exits 1 before producing any report, since a score computed over whichever paths happened to exist is misleading.

- **Inline suppression tolerates a note after the rule IDs.** `parseRuleIDs` split on commas and took each whole piece as an ID, so `// a11y-check:disable-next-line sheet-focus-return  (restored via Combine)` suppressed nothing — the directive looked right and the diagnostic still fired, which is a bad failure mode for a feature whose whole job is silencing a known-good line. Only the leading rule-ID-shaped token of each piece is read now. A note still cannot widen a suppression to rules that were not named.

- **SARIF emits repo-relative URIs without needing `--base-path`.** Its `artifactLocation` entries declare `uriBaseId: "%SRCROOT%"`, so a URI is by definition relative to the source root — emitting an absolute `/Users/...` path contradicted that and GitHub code scanning silently failed to attach annotations to any file. SARIF now defaults the base path to the working directory. An explicit `--base-path` still wins, and no other format assumes a root, so none of them changed.

- **`makeModifierFix` no longer relocates a trailing comment onto the line it inserts.** The insertion point came from `endPositionBeforeTrailingTrivia`, which stops *before* a same-line `//` comment, so the new modifier landed between the code and its comment. `.font(viewModel.titleFont) // swiftlint:disable:this no_swiftui_font` became `.font(viewModel.titleFont)` followed by `.accessibilityAddTraits(.isHeader) // swiftlint:disable:this no_swiftui_font` — the font line lost its suppression, the comment silenced a rule on a line that never triggered it, and `swiftlint --strict` failed the build. Any rule using `makeModifierFix` was affected, which is most of them; it surfaced on `CarePaths+CardView.swift:116` while checking the heading fix across six real files.

  The offset now steps over trailing spaces and one line comment, and only does so when nothing else separates the node from the newline — a single-line body (`… .font(.title) } }`) has real code after the node, so the node-end offset is kept and those fixes behave exactly as before.

- **`heading-trait-missing` now reads the enclosing view, and skips preview scaffolding.** The rule inspected only the `Text`'s own modifier chain, so a heading marked up correctly one level out was reported anyway. Classifying all 216 findings on a real app put 27 of them in that bucket, and all 27 were wrong or misplaced:

  - **A trait on an ancestor is no longer reported.** `VStack { Text(title).font(.themeHeadingXL) }.accessibilityAddTraits(.isHeader)` is correct markup; the rule flagged the inner `Text`. The pre-iOS 14 `.accessibility(addTraits:)` spelling counts too. The ancestor walk starts from the Text's `chainRoot`, not the Text node, because a Text's own modifiers are its syntactic ancestors — starting lower would read `.isHeader` on the Text itself as though a parent had supplied it.

  - **A child-merging container is reported instead of its `Text`.** Under `.accessibilityElement(children: .combine)` the children are not separate accessibility elements, so the trait belongs on the container. The finding is *retargeted* rather than dropped — the container genuinely lacks the trait, so the defect is real and was only ever on the wrong line. Multiple headings inside one merging container report it once.

  - **`#Preview`, `PreviewProvider` and `*_Previews` bodies are skipped.** Preview code is sample scaffolding, not shipping UI, so a missing trait there is not actionable. Detection is structural, not by name: a real `View` that merely has "Preview" in its type name still reports.

  On the app used for measurement this took 216 findings to 195 — 15 preview findings and 2 redundant ones removed, and 25 misplaced `Text` findings collapsed into 20 correctly-located container findings. Genuinely-wrong findings went from roughly 23% to 3%; what remains is a handful of monetary values styled with a heading token, which is semantic and wants an inline suppression rather than a rule change.

- **`textfield-missing-label` no longer loses a finding to a labelled sibling of an unlisted type.** Its source-text fallback — there for modifier chains split by `#if` — scanned 2 KB for `.accessibilityLabel(` and stopped only at six hardcoded constructors, so a labelled view of any other type let the scan run past it and claim its label for the field. The field then looked labelled and went unreported. A `ProgressView` beside a chat input hid a real defect that way.

  The fallback now decides "another view starts first" from the detected views' AST positions instead of a name list, which also means wrappers mapped in through `view_aliases` are counted. +2 findings, one of which is the chat input that surfaced it.

- **`button-group-missing-container-label` counts Toggles as well as Buttons.** A checkbox or switch list under a section header is the same grouping problem — each control announces its own label and the header that gives it meaning is never spoken — and a design system usually builds its checkboxes from `Toggle` with a custom style. The rule's messages now say "controls" rather than "Buttons".

- **Two guards so `view_aliases` does not trade coverage for noise**, both measured rather than assumed. Together they took aliasing from 218 new `image-missing-label` findings at **78% precision to 166 at roughly 99%** on the app used for measurement.

  **Tokens that carry their own accessibility label are no longer reported.** A design system often keeps the accessible name beside the token — an icon enum whose `a11yLabel` returns a string for four cases and `nil` for the rest — so `IconView(.messaging(.errorFill))` is announced while `IconView(.utilities(.externalLink))` is not, and nothing at either call site distinguishes them. A new `LabelledTokenScanner` indexes the case names such a property returns a value for, and the image rule skips an aliased wrapper naming one. This removed 33 false positives. The `default: nil` arm is deliberately not read as "everything is labelled": the unlabelled tokens are the majority and are never written down individually.

  **Aliases are ignored in files that do not import SwiftUI.** `DSIcon` in the measured app turned out to be a `UIView`, so aliasing it had the rules reading UIKit as SwiftUI — 16 false positives, including `let icon = DSIcon(...); icon.tintColor = ...`. Guarded, and the README now says to check the type before aliasing a name.

- **Cross-file indexes are built across every path before any file is analysed, and accumulate instead of overwriting.** `analyzeDirectory` rebuilt the index per directory and replaced it each time, so a run covering several packages had an index containing only the last one. Definitions almost always live in a different package from their call sites — the icon catalogue sits in a shared module while the call sites are spread across feature modules — which meant the token index was empty for every directory but one. `externallyTitledViews` had the same latent fault, so cross-package external titles were being missed too.

- **`options.view_aliases`: map a design-system wrapper to the SwiftUI view it renders, so every existing rule can see it.** Rules only examine calls whose name appears in `ViewHierarchyVisitor.recognizedViews` — a 25-entry list of SwiftUI's own types. Any app that wraps those types in its own components is therefore invisible to the whole rule set, and that is usually the largest single coverage gap. In the app this was measured against, `IconView(` appears **437** times and `NavigationButton(` **206**, against 235 raw `Image(` and 439 raw `Button(`; no image or button rule had ever looked at the wrappers.

  Aliasing resolves at detection time in the visitor rather than in each rule, so nothing rule-side changed: `views(ofType: "Image")` already accepted any name, it was only the gate that was hardcoded. A detected view keeps the name the author wrote in `sourceViewType`, so diagnostics read "IconView renders an image and is missing `.accessibilityLabel()`" and advice that cannot apply to a wrapper is dropped — an `IconView` is never told to use `Image(decorative:)`.

  Measured on 13 packages of that app: **821 diagnostics to 1,229**. `image-missing-label` 63 → 281, `missing-accessibility-grouping` 31 → 176, `icon-button-missing-label` 3 → 34, `duplicate-button-label` 28 → 36.

  Classifying the 218 new `image-missing-label` findings by hand: **169 plausible**, 33 on `.messaging(.errorFill)`-style tokens whose icon catalog already supplies an `a11yLabel` (the rule cannot see the catalog yet), and 16 caused by aliasing `DSIcon`, which turned out to be a `UIView` rather than a SwiftUI wrapper. So roughly **78% precision**, with both causes of the remainder known: resolving the icon catalog is the next piece of work, and aliasing a UIKit type is a configuration mistake the README now warns about.

  Two guards: a name the rules already know always resolves to itself, so a project cannot redefine `Image` or `Button` out from under them; and an alias pointing at a type the rules do not know is dropped at parse time rather than silently matching nothing.

#### Changed

- **`heading-trait-missing` now recognises design-system heading tokens, not just Apple's font styles.** The rule knew `.title`, `.title2`, `.title3`, `.largeTitle` and `.headline` and nothing else, which meant it saw almost nothing in any app with its own type scale — and most apps have one. On the Aetna Health iOS app it produced **5 findings against 380 `.font(.themeHeading*)` sites**, while that app's accessibility backlog carried **38 open "visual heading is not marked up as a heading" defects**. The rule was blind to precisely the defect class it exists to catch.

  Matching now works on the **font tokens** in the `.font()` argument, resolved in a fixed order: `heading_font_deny`, then `heading_fonts`, then the built-in styles, then a name heuristic for tokens containing `heading`, `header`, `title`, `headline`, or `display`. So `.themeHeadingXL`, `.appTitleLarge` and `.dsHeading2` are recognised with no configuration.

  **Subheadings are headings.** `.subheadline`, `.subtitle`, `.themeSubheadingM` and `subHeaderL` all report. WCAG 1.3.1 asks for anything that appears to be a heading to be marked up as one and makes no exemption for subordinate headings, so a section subheader that never reaches the Rotor is exactly the defect this rule exists to catch. An earlier revision of this change excluded `subtitle` and `subheadline` by name on the grounds that they are usually supporting text; that was the rule making a judgement that belongs to the content, and it would have silently dropped real subheadings.

  Scanning tokens rather than taking the leading identifier also handles chained, constructed and conditional fonts: `.themeHeadingL.weight(.bold)` reads as `themeHeadingL` rather than being missed, `.custom("AetnaSans", size: 17)` reads as `custom` and is never a heading, and `isHeader ? .themeParagraphMStrong : .themeParagraphM` is judged on its two paragraph branches instead of on the `isHeader` that chooses between them. That last one is not hypothetical — reading the condition as the font name reported two paragraph rows in `FindCare+CostEstimateLimitsView.swift` as unmarked headings.

  Measured on the same 13 Aetna Health packages: **5 findings to 211**, which matched an independent count of heading-font sites with no `isHeader` within ±6 lines. Every other rule's count was unchanged, confirmed against a control build of the previous commit.

- **Fonts passed in by variable are resolved to the token they hold** (new `FontConstantCollector`, mirroring the existing `ColorConstantCollector`). A variable's *name* is not evidence of its tier, and in this codebase it misleads in both directions: `subtitleFont` holds `.themeParagraphXS`, while `titleFont` holds `.themeHeadingM` in one component and `.themeParagraphS` in two others.

  So the old rule's handful of findings were mostly name-guesses. Of the **5** it produced on the Aetna Health app, **3 were false positives** — `InformationBannerView.swift:37` and `PharmacyInlineTitleView.swift:18` both report a `titleFont` that is declared `.themeParagraphS`, and line 41 of the same banner is a `subtitleFont` declared `.themeParagraphXS`. All three are gone, decided by the declared value rather than the name.

  Resolves `let`/`var` initialisers, single-expression computed properties, and function and init parameter defaults, including through one level of member access (`viewModel.titleFont`). Parameter defaults matter more than they sound: in a component whose fonts are injected, the stored properties carry no initialiser at all, so the signature is the only place the font appears.

  When one file declares the same name with two *different* fonts — two components that each have a `titleFont` — there is no way to tell which applies at a given call site, so the name is marked ambiguous and left unresolved rather than letting declaration order attach one component's type scale to the other's text.

- **Two config keys for type scales the heuristic cannot infer**: `options.heading_fonts` opts a token in (`brandJumbo`), `options.heading_font_deny` opts one out (`themeHeadingInline`). Deny beats allow, so a project that lists a token in both gets the safe answer rather than an arbitrary one. Both default to empty, so no existing project changes behaviour without asking.

- **`Documentation/A11yCheck.md` re-synced against `--list-rules`.** The techniques-repo page had not been touched since `cccad9d` (2026-09-25, the `fixed-height-clips-text` release) while roughly thirty rule-behaviour commits landed, so it had drifted into contradicting the sibling `a11y-check/README.md`. It claimed **45 rules across 24 WCAG criteria** and then listed 23 criteria and 43 rules.

  Three rules were entirely undocumented: `duplicate-button-label` (error, 2.4.6), `hidden-label-text` (warning, 1.3.1) and `button-group-missing-container-label` (warning, 1.3.1). The missing WCAG bullet was **2.1.2 No Keyboard Trap**, which the page's own `sheet-focus-return` entry already cited.

  Two entries described behaviour that had since been reversed, which is worse than an omission because a reader acts on them. `sort-priority-overused` was documented as a **warning** telling people to prefer restructuring the hierarchy; it is **info** and explicitly advisory, since deliberate use is correct and expected. `animation-missing-reduce-motion` still carried the old file-wide `withAnimation` sweep and a paragraph apologising for the false positives that the 2.2.2-scoped rewrite removed.

  Nine more entries were narrowed to match the rules as they now behave: `label-in-name` is **begins-with**, not contains, per 2.5.3's actual wording; `small-touch-target` measures the view's own frame, counts padding, and no longer asserts a failure it cannot establish under the Spacing exception; `missing-navigation-title` exempts a navigation *host* that does not own the title and accepts the deprecated `.navigationBarTitle()`; `button-used-as-link` requires an unconditional open and skips `.alert` `actions:`; `heading-trait-missing` covers design-system tokens and documents `heading_font_deny`; `fixed-font-size` exempts `@ScaledMetric`; `textfield-missing-label` cites 4.1.2 because a placeholder stops being spoken once a value is entered; `tap-gesture-missing-button-trait` honours a container trait; `picker-missing-label` reads the `label:` closure; and `image-missing-label` records the skips that keep it from asking for a label that would not compile.

  Verified by re-running the three checks that found the drift: documented rule IDs now equal `--list-rules` exactly in both directions (46/46, no phantoms), the WCAG list is identical to the criteria the registry cites, and every documented severity matches the registry — the sole reported mismatch being `hardcoded-color`, whose `info` default escalates to `warning` on foreground text via `severityOverride`, which the page describes correctly.

#### Fixed

- **Paragraph text held in a heading-named variable was reported as a missing heading.** The old check asked whether the font *text* contained a known style name, so the identifier `subtitleFont` matched `title` and `subheadline` matched `headline` — the variable's name decided the answer and its declared value was never consulted. Three of the rule's five findings on the Aetna Health app were this; see the resolution entry above.

- **`HeadingRules.swift` was missing its Apache header**, which this repository requires of every file.

- **The HTML report's "Issues by WCAG Criterion" chart labelled five criteria with their number twice** — a bar read `2.2.2 2.2.2` instead of `2.2.2 Pause, Stop, Hide`. `HTMLFormatter` kept its own 20-entry list of criterion names and fell back to the number when a criterion was absent from it, while the rules cite 24. `1.4.2`, `2.2.2`, `2.5.4`, `2.5.7` and `3.2.2` were all unnamed; the list also held shortened variants, so `2.4.4` and `2.5.8` disagreed with the names the conformance table on the same page prints.

  The chart now reads `ScoreCalculator.wcagCatalog`, the catalogue the scorer already uses, so one list covers all 52 criteria and the chart cannot drift from the rest of the report. Where a name is genuinely unavailable the label is the number once rather than twice. A test asserts every criterion any rule cites is both present in the catalogue and rendered with its name — it fails on the old code for all five.

  This is the same hardcoded-allowlist failure mode as the four already named in the Aetna Health analysis (view types, modifier names, constructor names, font tokens); it is the fifth, and the first in the reporting layer rather than in a rule.

- **`A11yCheckCoreTests.swift` was missing its Apache header.** The remaining test and fixture files still are.

- **Warning volume could drive a WCAG principle score to zero, so the principle half of the score stopped carrying information on any large codebase.** The principle score started as a pass rate over checked criteria and then subtracted the raw *count* of warnings from it — a count against a 0–100 percentage, floored at zero. Any principle holding a criterion with more than about a hundred warnings went to zero and stayed there no matter what else passed, which on a real repo is most of them.

  Measured on the CVS flagship Android app through the Kotlin port of this calculator, which carried the same arithmetic: Perceivable was `66.7 − 5,556` and Operable `88.9 − 807`, both floored to 0, and Robust was 0 for the unrelated reason that its single checked criterion fails. Three of four principles at zero, averaging 25.0.

  Warnings now scale a per-criterion credit through a saturating curve (`criterionCredit`) instead of being subtracted from the aggregate: a passing criterion is worth 1.0, a failing one 0.0, and one under review loses at most half its credit no matter how many warnings it carries. The principle score is the mean credit, so it is bounded in `0...100` by construction, still monotonically decreasing in warnings, and can no longer be zeroed by volume alone. The same app's principles become Perceivable 50.1 and Operable 63.3, with Robust still 0.0 on its own merits.

- **Principles with no rule coverage scored a free 100 and were averaged into the overall score, so the tool rewarded its own blind spots.** A principle whose criteria are all `notChecked` was assigned `100.0`, and the overall average then included it. The comment above the average said "only among checked criteria" and the code read `principleScores.values.filter { _ in true }` — a no-op filter that excluded nothing.

  The effect is largest where coverage is thinnest. On the flagship Android app no rule maps to any Principle 3 criterion, so Understandable contributed a clean 100 to a four-way average, worth **12.5 of the reported 61.5**. Adding rules would have *lowered* the score; removing them would have raised it.

  Uncovered principles are now absent from `principleScores` rather than present at 100, and the average runs over what was actually checked. `ScoreTerminalFormatter` prints `not checked` for a missing principle instead of defaulting it to `100.0`.

  Together the two fixes move the flagship Android score from **61.5 (D-) to 67.9 (D+)** against an identical 7,621 diagnostics and an unchanged 13 / 4 / 31 criteria split — the findings did not change, only the arithmetic over them. Neither fix touches the issue-density half of the score, which divides total penalty by file count and so still saturates near 100 on any large repo; that is a separate limitation and is not addressed here.

#### Known limits

Sampling the 211 findings by hand turned up two classes this rule cannot distinguish, both reported rather than silently filtered. **Both have since been addressed — see Fixed, above.** They are kept here because what was and was not settled matters:

- ~~**16 sit in `#Preview` / `PreviewProvider` bodies.**~~ Preview bodies are now skipped, but only for this rule — the "needs a tool-wide decision" reasoning still stands for every other rule. The real count was 15: the 16th was a `View` whose type name merely contains "Preview", and it correctly still reports.
- ~~**27 sit within ±12 lines of an `.accessibilityElement(children: .combine)`.**~~ The original caution was right not to assume child-to-merged-element propagation without a device test, and **that test still has not been run.** The guard added sidesteps the question rather than answering it: instead of suppressing the child, the finding is *retargeted to the container*, which needs `.isHeader` either way — so the fix does not depend on how propagation behaves. The ±12-line proximity heuristic was replaced by a real ancestor walk, which resolved the count to 25 Text findings collapsing into 20 container findings.

A limit this fix surfaced has since been fixed too — see **`makeModifierFix` no longer relocates a trailing comment**, below.

A font heuristic also cannot tell a structural heading from display text that borrows a heading token: avatar initials styled `.themeHeadingXXL` report, and correctly so by the rule's own definition. `heading_font_deny` is the wrong instrument for that, since the token is a real heading elsewhere. Value resolution narrows this to genuinely inline tokens — anything injected as a variable is now judged on what it holds.

## [iOS 26.8] - 2026-11-11

App Store release. The previously published version was **26.7**, so this release contains everything recorded below.

The app target's build number (`CURRENT_PROJECT_VERSION`) is `1`, and no bump is required: App Store Connect only requires a build number to be unique within a given version string, and 26.8 is a new version string.

The App Store description and other listing fields live in [AppStore.md](AppStore.md).

### App Store Release Notes

Copy the block below into the What's New field. Plain text, no Markdown — the App Store does not render it.

```text
New technique pages

• Show Borders — the Settings toggle that draws a border around buttons, previously called Button Shapes. The good example grows to fit the border; the bad one has a fixed width, so "Add to Cart" truncates to "Add to…" once the setting is on.
• VoiceOver Automation Testing — driving VoiceOver from a UI test with XCUIVoiceOverService, new in Xcode 27. The bad example is a fake heading whose spoken text contains the word "Heading", so a test checking for that string passes on an element the Rotor cannot reach at all.

New examples on existing pages

• Text Fields — three bad examples using a prompt for placeholder text, which leaves the field with no accessible name. Includes one where the prompt's contrast is fixed and the field is still wrong, and a long prompt that truncates even with a vertical axis.
• Scroll Views — a button inside a focusable scroll view that Full Keyboard Access can never reach, and a good example that makes a scroll view keyboard-scrollable without adding a button.
• Accessibility Hidden — hiding a field's visible label to stop VoiceOver repeating it, and why leaving it in place is the better answer.

Also in this release

• Fixed two contrast failures that were inside good examples: the unread badge on Tabs and the Delete button on the A11y-check page.
• Fixed the documentation screen reloading the page on every update, which lost your place and your back button.
```

### iOSswiftUIa11yTechniques

#### Added

- **New `Documentation/VoiceOverAutomationTesting.md`**, covering `XCUIVoiceOverService` — the API added in Xcode 27 / iOS 27 that drives VoiceOver from a UI test and returns what it speaks as a `String`. It matters because it closes the gap every other accessibility check leaves open: static analysis proves a modifier is *present in source*, and this proves the announcement *reaches the user*. Those are not the same claim, and the difference is where real defects hide.

  Named "Automation Testing" rather than "VoiceOver Testing" deliberately, and it opens by saying so: automation checks what VoiceOver *says*, it does not establish that a screen is usable, and it replaces no part of manual VoiceOver testing.

  The page documents the eight-member API, a screen-walk loop whose output is the actual VoiceOver reading order, and keyboard quick navigation through `typeKey(_:modifierFlags:)` — `ctrl+opt+cmd+H` jumps heading to heading, which is the closest automation gets to verifying a heading is reachable the way the Rotor reaches it.

  Most of the page is the traps, because all of them produce a **passing test that measured nothing**:

  - **`utterance` is truncated at 64 characters** and the trait is appended at the *end*, so for any label longer than roughly 55 characters the trait is cut off and invisible to the test. This is the dangerous one, because it inverts the result rather than erroring: asserting `!utterance.contains("Heading")` on a long label reports a defect that may not exist. It cost two wrong conclusions during the writing of this page — a `Button` was believed to discard its children's traits, when in fact it flattens its label into one element and *promotes* the traits onto it, and the trait was simply past the cut. Trait membership on long labels has to be settled with quick navigation, which reports where the cursor lands and cannot truncate.
  - `currentSpeech()` throws `noSpeech` until VoiceOver has focused something, so it must be anchored with one `moveForward()` first. A probe that swallowed those errors returned five readings of `<none>` and still passed.
  - `moveForward()` saturates silently at the last element — it repeats the final utterance forever rather than throwing — while `moveBackward()` is not symmetric and *throws* at the top of the screen. A forward walk needs repeat-detection; a backward rewind needs `try?`.
  - The VoiceOver cursor persists across app launches and test runs, and there is no API to focus the first element. A run that inherited a cursor parked on a tab bar read four elements, found no headings, and passed.
  - `ctrl+opt+H` is Home, not "next heading" — it backgrounds the app and invalidates everything after it.
  - A heading **level** only reaches the utterance when `.accessibilityHeading(.h1–.h6)` and `.accessibilityAddTraits(.isHeader)` are both applied. Apple does not document that the pairing is required, so a level set without the trait is silently inert: present in code, visible in review, never spoken.
  - The caption panel fills in progressively, so a screenshot taken immediately after a move catches it mid-speech with the trait missing. Screenshots of traits need a settle delay proportional to utterance length.

  It also documents **Rotor navigation, including custom rotors**, which are drivable from the keyboard: `ctrl+opt+cmd+Right`/`Left` cycles the rotor setting and VoiceOver speaks the new setting's name, so a test can enumerate which rotors a screen offers as well as navigate them, and `Down`/`Up` then move between entries. Rotor availability is context-sensitive — `.accessibilityRotor()` only joins the cycle while the cursor is inside the view it is attached to, so cycling from a page title returns only the built-in settings and makes a working custom rotor look absent.

  There is a section on **watching a run**, because the first experience of these tests is reliably confusing: you hear VoiceOver speaking but no simulator moves and Device Hub shows an idle device. Xcode runs UI tests on a *clone* of the destination simulator (`Clone 1 of iPhone 18 Pro` in the log), created for the run and destroyed after, never registered in the device list — so Device Hub cannot show it, while simulator audio routes to the Mac's default output regardless. `-parallel-testing-enabled NO` runs it on the real device instead, and the log tells you which one it used. The committed scheme should keep `parallelizable = "YES"`, since clones are what make the suite parallel in CI.

  What is genuinely out of reach is narrower than an API audit suggests: there is no way to focus a specific element (movement is relative only), and no command needing two non-modifier keys at once can be expressed, since `typeKey` takes one key plus modifier flags — that rules out the Quick Nav toggle (Left+Right together) and the gesture form of rotor cycling, along with touch gestures like the two-finger rotate, magic tap and escape scrub.

- **New "VoiceOver Automation Testing" page** (`VoiceOverAutomationTestingView.swift`), paired with the doc. Its good example is a heading that speaks "Store Hours Heading level 2" and can therefore be asserted on. Its bad example is a *fake* heading — the word "Heading" put into `.accessibilityLabel` with no header trait — which exists to make one point that only matters for automation: the fake's utterance contains "Heading", so a test asserting `utterance.contains("Heading")` **passes** on an element VoiceOver users cannot reach with the Rotor at all. A string assertion checks what was spoken, not what the element is. The same defect is caught statically by `a11y-check`'s `fake-heading-in-label` rule, so the page shows the runtime half of that pair.

- **New `VoiceOverAutomationExampleUITests.swift`** in the UI test target, a runnable reference for the patterns in the doc: rewinding the cursor, reading to the end of a screen, keyboard quick navigation, and asserting that the fake heading is absent from the `VO-Cmd-H` sequence while the real one is present. Every guard carries a comment naming the failure it prevents, because each omission yields a passing test that measured nothing.

- **New `FIGMA-ANNOTATIONS-SKILL.md`**, a second skill file covering the *design* stage, where `SKILL.md` covers the code stage. It is the rule set an AI must follow when asked to annotate an iOS design in Figma for accessibility.

  The file exists because AI design annotation fails in three consistent ways, and generic WCAG guidance does not address any of them:

  - **Volume.** It annotates every layer, including everything the design already says — "this is a button" on a button, a passing contrast ratio on every text node, the visible label as the accessible name. Forty notes where six belong, which means the reviewer stops reading and the ones that mattered are lost. Countered with a hard ceiling of 10 element annotations per screen, one annotation per element, one annotation per repeating component, and zero for design-system components whose accessibility is already specified.
  - **Platform.** It annotates iOS designs in web ARIA vocabulary: `alt text`, `aria-label`, `role="button"`, `aria-live`, `tabindex`, landmark regions, skip links, `H1`–`H6` as HTML tags, `px`, breakpoints, hover states, focus rings. Landmarks and skip links do not exist on iOS at all. Countered with a 20-row banned-vocabulary table mapping each term to its iOS equivalent, plus two mobile-specific traps — breakpoints (iOS has size classes and Dynamic Type) and `Portrait only`, which fails 1.3.4 for anyone with a mounted device.
  - **Content.** The annotations that survive are wrong on their own terms: roles inside labels ("Refill button", heard as "Refill button, button"), labels that do not contain the visible text and so fail 2.5.3 Label in Name, hints on every control when hints are optional and most users switch them off, hints that name the gesture ("Double tap to…") when VoiceOver already says that, headings faked by putting "heading" in the label so they never reach the Rotor, and group labels without `children: .contain`, which silently overrides every child control's visible name. Countered with exact grammar per annotation type.

  Structure: ten stated principles; a closed set of nine annotation types (`Name`, `Component`, `Value`, `Hint`, `Heading`, `Group`, `Order`, `Focus`, `Announce`) expressed as `Key: value` lines, which work unchanged in a native Figma Dev Mode note, in any annotation plugin, or in a handoff doc; a four-question gate that must return "name the defect this prevents" before an annotation may be written; explicit annotate / never-annotate lists; a screen-level block that absorbs what AI otherwise spreads across dozens of element notes (page title, heading structure, Dynamic Type reflow intent, orientation, contrast, target size, motion, components); a 25-step self-check including three greps of the model's own output, one for web terms, one for SwiftUI API and one for list semantics; a WCAG 2.2 criterion table; and a modifier table mapping every annotation to the SwiftUI it builds to, so design and engineering share one vocabulary.

  One principle governs *where* an annotation lives rather than what it says, and it is the one that matters most for AI-assisted work: **put the value in the Figma properties panel, not a callout on the canvas.** Select the image and type the alt text into its description field; set a heading component's `level`; set the component variant. The reason is that a property is structured data attached to the layer, while a canvas callout is a separate text node that merely sits near something, joined by a line no tool can follow — so an AI generating an accessible prototype or SwiftUI code can read a property reliably and can only guess at a callout's target, and guessing wrong silently puts the alt text on the wrong image. Properties also travel with the layer through instance swaps and reflows, where callouts detach or end up pointing at a neighbour, and they keep the canvas readable. The order of preference is fix the component → set the property → write a callout, with callouts reserved for the cross-element concerns no single field can hold: `Group`, `Order`, `Focus`, `Announce`, gesture alternatives, and the screen block. The file is explicit that this is not a loophole — a redundant label is still redundant in a properties panel, and the budget does not rise.

  Four more principles are "do not annotate this" rules, because each names a case where the annotation is not merely wasted but actively harmful:

  - **Never annotate visible text as a label.** The failure is not only clutter. A retyped label is rarely byte-identical to the visible text — "Refill" becomes "Refill prescription", "Done" becomes "Save" — and the moment it differs, the accessible name no longer contains the visible label, so the annotation *manufactures* a 2.5.3 Label in Name failure in code that was already correct. It also produces redundant code: a developer handed `Name: Refill` writes `.accessibilityLabel("Refill")` on a `Button("Refill")`, and the same string now exists twice, is localized twice, and will be updated in one place only.
  - **Never annotate traits.** The same mechanism, one level up. `Trait: Button` or `.accessibilityAddTraits(.isButton)` in an annotation gets implemented as that modifier, on a `Button` that already has the trait. The key is therefore `Component:`, which names the design-system component (`Button`, `Link`, `Segmented control`) and carries the one instruction that matters — use the native control, and the trait arrives for free. Best case is that the designer picks the right Figma component and the annotation disappears entirely.
  - **Never annotate default reading order.** A plain vertical stack is already correct. The narrow real case is a multi-column or grid layout whose columns interleave — a two-column plan comparison sweeps leading-to-trailing and reads "Plan A, Plan B, $20, $30", pairing every price with the wrong plan. And the fix is annotated as *containers* ("group each column, read fully before the next"), never as a numbered list of leaves, which is fragile and renumbers whenever an element is added.
  - **Annotate the bare minimum, which is images and decoratives.** An informative image's meaning is the one thing genuinely unavailable to both a developer and VoiceOver, so it needs a name. Everything else — a `>` caret, a `+` on an "Add to Cart" button, a trailing arrow on "Continue", dividers — gets hidden with no name, because the visible text already names the control. Leaving a glyph unmarked produces an empty VoiceOver stop, or an auto-name read as "chevron dot right"; annotating it produces "Refill, chevron right". The preferred delivery is the properties panel — mark the layer decorative in its field and write no callout at all — and when no field exists, **each decorative element gets its own callout**. A single note reading `Decorative: thumbnail, caret, divider` looks economical but records nothing about which three layers it meant, which is the same ambiguity the properties-panel principle is about, with a failure mode that is silent because an unmarked glyph still renders fine.

  Two more points are deliberately argued rather than asserted, because both are places the existing guidance in this repo is more specific than the WCAG text:

  - **Hints are optional**, so a hint can never be the only place information lives. The file names the five interactions where one is genuinely required — long press, row swipe actions, drag and drop, context menu, custom gesture — and tells the model to delete every other hint. Each of those five also requires a visible single-tap alternative, annotated as part of the design, since a gesture-only control fails 2.1.1 and 2.5.1 regardless of how well it is hinted.
  - **Dynamic Type is annotated as reflow intent, not a pixel target.** Body text runs 17pt to roughly 53pt at AX5, over 300% and well past the 200% that 1.4.4 requires, so a target size is the wrong spec. The annotation states what must not happen — no truncation, no fixed heights, no single-line limits — and if a layout cannot survive it, the instruction is to design the large-text variant rather than annotate `text may truncate`.

  Headings are the one semantic the file expects to be annotated on most screens, since Figma renders a heading and a large bold label identically and a screen with no heading structure has no Rotor navigation at all. The exemption is a design that uses heading components with the level exposed in the properties panel, in which case the structure is already specified and nothing is annotated.

  Two fix-order rules keep the budget from being spent on near-duplicates:

  - For a **generic or repeated label** — a column of "Edit" buttons, twelve "Refill" buttons — try combining focus before adding unique names. "Email Address" + "Edit" combined is one stop reading "Email Address, Edit", already unique, with no duplicated strings and nothing to resync when the field is renamed. Unique names are the fallback for when combining would swallow a heading, merge two distinct actions, or has nothing adjacent to combine with. The order is: fix the component → combine focus → annotate a unique name.
  - For **grouping**, `combine` and `contain` are not interchangeable, and a group *name* without `contain` silently overrides every child control's visible name — a 2.5.3 failure introduced by the annotation.

  Two limits follow from the properties-panel principle and are stated in the budget rule. The ceiling of 10 counts **callouts**, not properties-panel values — a field entry is the design specifying itself, not a note competing for attention, so being over the ceiling prompts "which of these belongs in a property" before "what do I delete". And **one callout points at exactly one element**: a note spanning several layers leaves no record of which layers it meant.

  The worked example is a 12-row prescription list, shown first as the 32-annotation output AI typically produces with each error attributed, then as the correct set — 4 properties, 5 callouts, and one screen block. The point of the pairing is that the 32 notes miss every defect that would actually ship on that screen: the badge is never spoken (an iOS badge is not read by VoiceOver on its own), the heading level is unknown, 24 identically-named icon buttons are indistinguishable in the swipe order, and swipe-to-archive is undiscoverable with no alternative. The correct version splits the two halves explicitly — thumbnail, caret, divider, and heading level set as properties with nothing on the canvas; five callouts for the things that are *relationships* and so cannot live in any field. The one-callout-one-element rule is visible in it too: the Refill and Directions buttons get separate notes despite nearly identical reasoning, because one note spanning both would leave a developer guessing which name belongs to which button.

  Filed under the app rather than the CLI: it is project documentation, like `SKILL.md`, and ships no rule the checker can run. Static analysis sees Swift, not Figma.

- **`FIGMA-ANNOTATIONS-SKILL.md` is now installable as a skill, where before it could only be pasted.** Two things stopped it loading. Its frontmatter `name` was `iOS Accessibility Design Annotations` — title case with spaces, where a skill name must be kebab-case and match its containing directory — and the file sat at the repository root rather than in a skills directory, which is the only place a skill is discovered. Renamed to `figma-a11y-annotations` and exposed at `.claude/skills/figma-a11y-annotations/SKILL.md`.

  The new path is a **symlink to the root file, not a copy**, so there is one source of truth. A 663-line rule set duplicated across two paths in the same repository drifts, and the drift is silent: the pasted copy and the loaded copy would disagree about the annotation budget with nothing to flag it. Verified that skill discovery resolves the symlink.

  Nothing moved, so the `FIGMA-ANNOTATIONS-SKILL.md` link in `README.md` still resolves and the paste-into-Figma-AI workflow is unchanged. Only the H1 carries the human-readable title now; the `name` field is an identifier, and it was being used as a heading.

  `SKILL.md` at the root has the same two problems — `name: iOS SwiftUI Accessibility` and no skills directory — so the README instruction to copy it into `~/.claude/skills/` does not currently produce a loadable skill. Left alone here rather than fixed in passing, because renaming it changes the identifier for anyone who has already installed it and that deserves its own change.

- **New Show Borders technique** (`ShowBordersView.swift`, `Documentation/ShowBorders.md`), the sixth preference-detection technique alongside Increase Contrast, Reduce Transparency, Reduce Motion, Smart Invert, and Dim Flashing Lights. The setting previously appeared in the repo only as a status row in `ATdetectionView.swift`, with no technique page.
  - Titled for the current Settings label. Reading `BUTTON_SHAPES` from `AccessibilitySettings.bundle` across the installed simulator runtimes shows `Button Shapes` on iOS 26.0 and `Show Borders` on 26.3, 26.4, 26.5, and 27.0. Only the label changed: the preference key is still `BUTTON_SHAPES` and the API is still `accessibilityShowButtonShapes`. The page and the docs both record the old name so the Settings steps work on either version.
  - Both examples are the basic SwiftUI `Button` with a text label, which renders as plain tinted text with no border or fill. They are identical while the setting is off and differ in two modifiers.
  - Good example: `.frame(minHeight: 44)` with no fixed width. With the setting on it adds padding and strokes a border in `Color.accentColor`, and grows to fit so the label is not clipped.
  - Bad example: a hardcoded frame with `.lineLimit(1)`. It reserves horizontal room with the setting on but draws no border, and the fixed width forces that room out of the label, so "Add to Cart" truncates to "Add to…". Carries one deliberate `line-limit-1` error (1.4.4), the only finding in the file.
  - The bad example's frame and reserved room use `@ScaledMetric` rather than raw points. A first attempt hardcoded `width: 100`, which left about 13pt of slack at the default text size and none above it: at Dynamic Type XXL the label measures 104pt, so it truncated with the setting off and demonstrated a Dynamic Type bug instead. Scaling the frame and the reserved room together holds the relationship at every text size, verified by measuring the label against the frame across all twelve content size categories (`offFits` and `onTruncates` both true from `extraSmall` through `accessibilityExtraExtraExtraLarge`).
  - The docs are scoped to SwiftUI and to the mechanics of the setting. Earlier drafts carried two incorrect WCAG claims, both now gone: that a text-only button fails 1.4.1, and that the border must meet 3:1 for 1.4.11. Neither holds — a standalone button is distinguished by position and label as well as color, and 1.4.11 does not require a boundary on a control that has visible text. Both criteria are off the list; 1.4.4 Resize Text is the one the examples exercise. UIKit API links were also dropped, since this is a SwiftUI techniques project.
  - Both states of both examples were verified by rendering the view with the `accessibilityShowButtonShapes` branches inverted, because the setting cannot be set programmatically. `accessibilityShowButtonShapes` is read-only so it cannot be set with `.environment()` in a `Preview`, and writing `com.apple.Accessibility ButtonShapesEnabled` via `simctl` has no effect even across a simulator reboot.

- **Demo pair for hidden label text** on the `AccessibilityHidden` page, and `Documentation/AccessibilityHidden.md` rewritten to cover it. The good example leaves the visible `Text("Email address")` in the accessibility tree *and* names the `TextField`, which is the web's behaviour and means the label is heard in two places. The bad example hides it. Verified that the checker reports the bad example and not the good one, and not the existing page's badge counts.

  The page was **restructured to the convention the other 109 pages use**, because the first version of this pair invented its own. Pages with more than one example per polarity use a single plural `Good Examples` heading followed by named sub-examples (`Good Example Visible Label Text Not Hidden`), with every good example grouped before the bad ones — not interleaved `Good Example 2` / `Bad Example 2` pairs, which no other page in the repository does. The existing container example is now `Good Example Decorative Badge Numbers Hidden` / `Bad Example Parent Container Hidden`, so both examples on the page are named rather than one being nameless and one numbered.

  `1.3.1 Info and Relationships` added to the page's criteria list, which previously named only 1.3.2 and 4.1.2.

#### Changed

- **App Store listing counts updated for this release** in [AppStore.md](AppStore.md): 89 techniques to **91**, and a11y-check's 45 rules to **46**. Both were correct for 26.7 and are the two numbers in the listing copy that go stale with every release, so they are checked at submission rather than tracked continuously. The criteria count is unchanged at 24.

- **Text Fields gained a second bad example: placeholder text supplied with the `prompt:` parameter.** The page already had a bad example using the label argument as a placeholder (`TextField("First Name", text: $fnameBad)`), but nothing covered `prompt:`, which is the modern way to write the same mistake and reads as the more deliberate, more correct-looking one.

  The new **Bad Example Using `prompt` placeholder text** section holds five fields — First Name, Last Name, Password (`SecureField`), Email, Phone Number — each written as `TextField("", text: $x, prompt: Text("First Name"))`: empty label argument, placeholder in the `prompt:`. A `prompt:` only draws placeholder text, so these fields have an empty accessible name, which is exactly what the page's own UI test comments already record about the older bad fields (`phoneBad` "has an empty label"). The placeholder also disappears on data entry and has insufficient contrast, so the label is lost for sighted users too.

  The `Details` disclosure names the near-miss variant as well, because it is the one that looks fixed and is not: `TextField("First Name", text: $fname, prompt: Text("First Name"))` is **also** an unnamed field, because a `TextField`'s label argument is not exposed as its accessible name either. Only `.accessibilityLabel` or `LabeledContent` names a `TextField`. Both forms are errors under `textfield-missing-label`; the page intro and `Documentation/TextFields.md` now say not to use a `prompt:` in place of a visible label.

  A third bad example, **Bad Example Using `prompt` with Fixed Contrast**, follows it, because a developer's claim that the `prompt:` contrast can be fixed while a plain placeholder's cannot turns out to be **true**, and it is worth showing on device. A `prompt:` takes a `Text`, so `.foregroundColor` on it is honored; the label argument is a `String` with nothing to attach a modifier to. Measured on an iPhone 18 Pro simulator on iOS 27.0 by sampling the rendered pixels:

  | Written as | Light | Dark |
  | --- | --- | --- |
  | `prompt: Text("First Name")` | 1.72:1 `rgb(197,197,199)` | 2.23:1 `rgb(70,70,73)` |
  | `.foregroundColor(.primary)` | 21:1 | 21:1 |
  | `.foregroundColor(Color(UIColor.label))` | 21:1 | 21:1 |
  | `.foregroundColor(Color(UIColor.secondaryLabel))` | 3.44:1 | 6.36:1 |
  | `.foregroundColor(.black)` | 21:1 | invisible |
  | `.foregroundStyle(.primary)` | 1.72:1 | 2.23:1 |

  So the system placeholder color fails 1.4.3 in both appearances, and three of the six spellings fix it. The section's three fields are the three outcomes worth seeing: `.primary` passes in both modes, `Color(UIColor.secondaryLabel)` still looks like placeholder grey and fails light mode at 3.44:1, and a hardcoded `.black` is 21:1 in light mode and draws black-on-black in dark mode, where the placeholder vanishes entirely. 1.4.3 was added to the doc's criteria list.

  Two near-misses are documented because both look like they should work: `.foregroundStyle(.primary)` on the prompt is ignored and leaves the system color, while `.foregroundStyle(Color.black)` works — it is the hierarchical `.primary` style that is dropped, not `.foregroundStyle`. And `.foregroundStyle` on the `TextField` itself colors the entered text but not the placeholder. `.bold()` changes the weight but not the color.

  The section stays under **Bad Examples**: fixing the contrast repairs one of three defects, and the fields are still unnamed with text that still disappears on entry.

  A fourth bad example, **Bad Example Using a Long `prompt`**, answers the next question: whether a long prompt truncates, and whether `axis: .vertical` rescues it. It does truncate, and the axis does not rescue it. Both fields carry the same 87 character placeholder and both clip to one line with an ellipsis; the second is written with `axis: .vertical` and truncates identically. The axis grows the field for the **value**, not the placeholder — the same string entered as the value wraps onto two lines, while as a `prompt:` on the same field it stays on one.

  Dynamic Type then breaks the two spellings in opposite ways, measured at Accessibility Extra Large by sampling glyph heights: the no-axis placeholder **does not scale at all** (39px of glyph height against 87px for the body text beside it, a 1.4.4 failure), while the `axis: .vertical` placeholder does scale to 66px but the field stays one line tall, so the text is clipped top and bottom *as well as* truncated at the end. The only arrangement that wraps is a `ZStack` with a real `Text` behind the field driving the height, which makes it a `Text` rather than a placeholder — so the honest advice is the one the good examples already follow: put long instructions in visible label text, which wraps and scales, or in `.accessibilityHint`.

  The existing `LabeledContent` bad example's `Details` text was renumbered from "second" to "fifth" to match the new order. UI tests were left alone — the new fields carry `.accessibilityIdentifier`s (`fNamePromptBad`, `lNamePromptBad`, `passwordPromptBad`, `emailPromptBad`, `phonePromptBad`) but no assertions were added, since `testTextFields` could not be run here.

- **Scroll Views gained a second bad example: a `Button` inside a `.focusable()` `ScrollView`.** `ScrollViews.md` already documented that a scroll view can be made `.focusable()` as an alternative to putting a focusable control inside or after it. What it did not say is that the two fixes are mutually exclusive. Once the `ScrollView` itself is `.focusable()`, Full Keyboard Access treats it as a single focus stop, so a `Button` inside it can never be reached or activated — the control is on screen, visible, and unusable by keyboard.

  The doc now carries that as a `WARNING` nested under the existing bullet, and the demo page shows it. The `Bad Example` section became `Bad Examples` with two sub-headings, following the `CheckboxesView.swift` pattern: **Bad Example Button Inside Focusable Scroll View** (`.focusable()` on the `ScrollView` plus `Button("Button 101")` at the bottom of the content) and **Bad Example No Focusable Control** (the pre-existing plain `ScrollView` that Full Keyboard Access cannot scroll at all). Each has its own `Details` disclosure with a matching `.accessibilityHint`. The new example leads, since it is the one the `WARNING` is about and the one that pairs with the good examples; the pre-existing one reads as the baseline case after it.

  The focusable-with-a-button example was briefly sitting in the good-example region of the file, immediately after the good `ScrollView` and before the good example's `Details` disclosure, where it read as a second endorsed technique rather than the trap it is. It is now below the red divider. The good example's `Details` text and the view's intro paragraph were updated to match the doc, so the page and `ScrollViews.md` state the same rule.

- **Scroll Views gained a second good example: `.accessibilityRespondsToUserInteraction(true)` instead of a `Button`.** The existing good example relies on a `Button` inside the `ScrollView` to give Full Keyboard Access a focus stop, which is not always appropriate — a scroll view of purely static content has no reason to carry a button. The new example instead puts `.accessibilityRespondsToUserInteraction(true)` on the first element inside the `ScrollView` (`Text("Row 0")`), making that row focusable so the arrow keys can scroll.

  The modifier goes on the first element *inside* the scroll view, not on the `ScrollView` itself. On the `ScrollView` it behaves like `.focusable()` and collapses the whole thing into one focus stop, which is the failure the first bad example demonstrates. The two good examples are therefore the same shape — an unfocusable `ScrollView` with a focusable first child — differing only in whether that child is a `Button` or static text opted into the focus order.

  `Good Example` became `Good Examples` with two sub-headings (**Button Inside Scroll View**, **Accessibility Responds To User Interaction**), each with its own `Details` disclosure and `.accessibilityHint`. `ScrollViews.md` gained a matching nested bullet plus Apple documentation links for `accessibilityRespondsToUserInteraction(_:)` and `focusable(_:)`.

  Note the deliberate tension with `AccessibilityRespondsToUserInteraction.swift`, which uses this same modifier on static text as a *bad* example: there it forces focus onto text that does nothing when activated. Here the focus stop has a purpose — it is what makes the scroll container reachable — so the same API is correct in one file and wrong in the other. The `Details` text says so explicitly rather than leaving the two pages looking contradictory.

#### Fixed

- **`SKILL.md` is now installable as a skill, closing the gap left open when `FIGMA-ANNOTATIONS-SKILL.md` was fixed.** It had the same two problems: its frontmatter `name` was `iOS SwiftUI Accessibility` — title case with spaces, where a skill name must be kebab-case and match its containing directory — and it sat at the repository root with no skills directory, which is the only place a skill is discovered. Renamed to `ios-swiftui-accessibility` and exposed at `.claude/skills/ios-swiftui-accessibility/SKILL.md` as a **symlink to the root file**, so there is one source of truth rather than a 486-line rule set duplicated across two paths that would drift silently. Only the H1 carries the human-readable title now; the `name` field is an identifier and was being used as a heading.

  This changes the identifier for anyone who installed it under the old name, which is why it was deferred rather than fixed in passing when the Figma skill was corrected.

  **The README's install instruction was wrong independently of the rename.** It said to copy the file to `~/.claude/skills/`, and a loose `SKILL.md` placed directly there is never discovered — a skill needs its own directory whose name matches the skill's `name`. So the documented route did not work even before the frontmatter was considered. It now gives the full path, `~/.claude/skills/ios-swiftui-accessibility/SKILL.md`, and says explicitly that the loose form is not picked up. The Figma skill's install line gained its matching path for the same reason.

- **`SKILL.md` disagreed with itself about how large the project is, and both numbers were stale.** The frontmatter said 46 static analysis rules while the footer said 41, alongside "85+ technique examples". Counted from source rather than trusted: `registerBuiltInRules()` registers **46** rules carrying **24** distinct WCAG criteria, and the techniques index holds **91** entries. The footer now reads 91 / 46 / 24, matching the frontmatter. `README.md` carried the released 26.7 figure of 45 rules in two places and is now 46 as well.

  `AppStore.md` still says 45 rules and 89 techniques, which is correct for what shipped in 26.7 and needs updating as part of the next submission rather than now.

- **`SKILL.md` had no Apache 2.0 copyright footer**, which `CLAUDE.md` requires of every file in the project and calls a legal requirement for the repository. Added with the 2026 year, matching the file's creation year.

- **The README's description of the Figma annotation skill had drifted from the skill itself**, in the one direction that matters: it told readers the file says to *never* annotate control types and to "pick the right Figma component instead, so there is nothing to annotate". That rule has since been inverted — the skill's section is titled "Control types — name everything that is not a button", on the argument that a switch drawn as a pill and a button drawn as a pill are the same picture, so a developer's default reading of any tappable element is *button* unless something says otherwise. A reader following the README would have deleted exactly the annotations the skill now requires.

  Three smaller corrections in the same sentence: traits are described as the thing never annotated (which is still true, and is a distinct rule from control types — a trait tells the developer to write a modifier onto a control that already has it); Dynamic Type is added to the never-annotate list, since it was removed from annotation entirely in favour of handing over a large-text design; the banned-vocabulary table is given its current size of 22 rows; and "four of the principles" became "several", since the README's own list of four no longer corresponds to any four principles in the file. The claims that were checked and are still accurate: ten principles, no annotation quota, nine annotation types, 25 self-check steps.

- **Unresolved merge conflict markers committed into `SKILL.md`.** `<<<<<<< HEAD`, `=======`, and `>>>>>>> 40d6936` were live on `main` inside the Reading Order / Grouping section, so the published coding skill — the one the README tells people to copy into `~/.claude/skills/` — shipped with raw conflict markers and a duplicated rule.

  Resolved as the union of both sides rather than by picking one, since each carried something the other lacked. The feature side contributed the `children: .contain` plus container-label rule for groups of related buttons, which documents the shipping `button-group-missing-container-label` rule; HEAD contributed the fuller ZStack source-order prose, the note that overusing `.accessibilitySortPriority()` across many elements makes reading order unmaintainable (which documents `sort-priority-overused`), and the code examples. Both of those rules were confirmed present in `a11y-check --list-rules` before resolving, so neither bullet could be dropped. The two sides' ZStack bullets were duplicates and HEAD's are strict supersets, so only one copy survives.

  Also added the warning that was in neither side but is in the project's own `GroupingControls.md`: a container `.accessibilityLabel` *without* `.accessibilityElement(children: .contain)` overrides the visible label text of every control inside the group and causes a Label in Name failure (2.5.3). It now has a good/bad code pair, since it is the kind of mistake that reads as correct.

  The commit the marker named, `40d6936`, no longer exists in the repository — it was rebased away — so the conflict could not be re-resolved with `git` and was resolved from content.

- **Two real contrast failures inside good examples**, found once the contrast rule could see them. Classifying all 25 `color-contrast-insufficient` findings showed 23 on bad examples and 2 on good ones, both genuine:
  - **Tabs** (`TabsView.swift`): the unread badge in the good custom-tabs example used white on `Color.red`, which is 3.5:1 — short of the 4.5:1 its small bold text requires. Now uses the crimson the file already defines. The badge being `.accessibilityHidden(true)` does not excuse it: 1.4.3 protects low-vision sighted users, not VoiceOver users, and the count is conveyed visually. The matching bad example keeps `Color.red` deliberately.
  - **A11y-check** (`A11yCheckView.swift`): the good gesture-alternative example's `Button("Delete")` used `.foregroundColor(.red)`, 3.5:1 against the default background — a good example of WCAG 2.5.1 that failed 1.4.3. Now crimson, which clears 4.5:1 against both the light and dark backgrounds, so no `colorScheme` ternary is needed. Verified with the tool rather than by hand; an initial hand-estimate of crimson-on-black was wrong.
- **`WebViewDocs.updateUIView` reloading the documentation on every SwiftUI update** (`ContentView.swift`). The method called `webView.load(URLRequest(url: url))` on each update, resetting the page and discarding the web view's back-forward list. `url` is a constant, so the body is now empty. No visual change.

- **`FIGMA-ANNOTATIONS-SKILL.md` had no coverage of list semantics, so it passed the one web-platform error its banned-vocabulary table was built to catch.** Found by pointing the skill at a real annotated CVS file rather than a synthetic fixture: the existing AI annotations on the H100 Caregiving landing page used `accessibilityContainerType: .list` with `Announce list count: "List, 2 items"` twice, and nothing in the skill rejected either.

  The word "list" appeared ten times in the file before this change and every one was ordinary English — "a list of 12 cards", "a numbered list of leaves". Never as a semantic to reject. The gap matters because the annotation is **unimplementable**, not merely verbose: SwiftUI exposes no list role, no item count, and no container-type API at all, and while UIKit does have `UIAccessibilityContainerType.list`, it produces no "list, N items" announcement and SwiftUI cannot reach it. A developer handed that annotation either ignores it or hand-rolls a fake announcement on appear.

  Three existing guards each came close and all three let it through, which is why this needed more than one edit. The `role=` row catches `role="list"`, but that is not what gets written. The trait-API row says "any iOS *trait* API", and `accessibilityContainerType` is a container API, so it is arguably out of scope. And most seriously, **`Announce: "List, 3 items"` contains no banned term whatsoever** — it passes the self-check's web-vocabulary grep and its SwiftUI-API grep cleanly, and the `Announce:` key actively sanctions it, since that key does map to a real `UIAccessibility.post(notification:)` call. The failure was therefore not a missing table row but an existing key blessing the error, so the fix is a table row *and* a prohibition inside the `Announce:` rules *and* a dedicated self-check step that states it is the only step which catches this.

  Step 20's grep targets the specific tokens — `role="list`, `listitem`, `setsize`, `posinset`, `containerType`, `list count`, `"List,` — and says so explicitly, because an earlier draft grepped the bare word "list" and flagged ten legitimate uses in this very file ("a list of 12 cards", "a numbered list of leaves") along with any annotation describing a design in plain English, such as `Component: Button — the row styling reads like a list row`. Describing appearance is not asserting a semantic. The test the step now gives is whether a SwiftUI developer could implement the line: `Component: Button` yes, `accessibilityContainerType: .list` no.

  Two rows added to the banned-vocabulary table, taking it to 20: one for `role="list"` / `role="listitem"` / `aria-setsize` / `aria-posinset`, and one for `accessibilityContainerType: .list` / `List, N items` / `Announce list count`. Both resolve to "nothing" — each row is already its own VoiceOver stop and the swipe order carries the sequence. Where a count genuinely carries meaning, it belongs in the section heading rather than a container role.

- **A text character is not an icon — never named, never marked decorative.** The file already said never to mark a layer containing text as decorative, but it never said the symmetric thing: never give a text character a `Name:` either. Only half the boundary was written down, and the status-icon rule ("a status icon that stands outside a control must be named") reads as though it covers a required asterisk, which is how an annotation pass came to put `Name: Required` on a `*`.

  `*`, `•`, `→`, `✓`, `×` typed as text are **text**, however symbolic they look, and text is read. Both errors treat text as non-text content, and they are two halves of one rule: an initials monogram is not an icon because it *contains* text, and a required asterisk is not an icon because it *is* text.

  The rule also says where the real problem lies when such a symbol is unclear. A bare `*` with no legend on the screen is a **content** problem: the visible label should say `required`, or the field's own name should carry it. Annotating the character does not fix an unexplained convention, it adds a second place for it to be unexplained.

- **A glyph on a link names the destination, so link glyphs are informative.** The decorative test the file had given — "what does a sighted user lose if it disappears?", refined to "does the adjacent text duplicate it?" — gets a chevron and a `+` right and gets every link glyph wrong. A phone icon beside "Call member services" looks like pure duplication, since the word *Call* is right there, and it is not: the word names the **action** while the icon names the **destination app**, which is something a user is entitled to know before activating.

  So the distinction is now stated as **affordance versus destination**. A chevron says only that something is tappable and names no destination at all, which is why it is decorative. A phone icon, mail icon, external-link arrow, document icon or map pin each says where activating goes, which is why they are informative and take a `Name:`. Self-check step 8 now runs that check on link glyphs by name.

  The "destination" framing then invited its own error, so the rule names it: **the name is a noun, never the action.** `Name: Phone`, not `Opens the dialler`. The glyph is a static image and opens nothing — the *link* does — so attributing the link's behaviour to the image is both wrong about the element and a behaviour claim of the kind the file rules out elsewhere. Both link glyphs in the showcase were written the wrong way first (`Opens the dialler`, `Opens outside the app`) and are now `Name: Phone` and `Name: External`. Principle 3's informative-image rule picked up the same clause: describe what it communicates, not what it depicts, **not what activating it does**, and never its file name.

  The showcase's phone glyph was `Decorative — hidden.` on the duplication reading and is now `Name: Opens the dialler.`, with the destination wording dropped from the link's own annotation so the two channels do not repeat each other.

- **Every control that is not a button is now named; the two bounded exceptions became one general rule.** Links and disclosures had each been carved out of the `Component:` removal separately, and annotating a real form showed why that was the wrong shape. A switch drawn as a pill, a picker drawn as a row with a chevron, a segmented control drawn as two tabs, a stepper drawn as `− 2 +` — each is a rectangle with text to a reader, and each carries accessibility behaviour that arrives free from the native control and must be hand-rolled from nothing otherwise.

  The statistical argument that justified the link carve-out generalises to all of them: a native iOS app is overwhelmingly buttons, so an unfamiliar tappable element is read as a button unless something says otherwise, and the design very often cannot say otherwise. So the rule is now **name the control, the word alone** — `Link`, `Switch`, `Picker`, `Date picker`, `Segmented control`, `Stepper`, `Slider` — with **a button as the one control never named**, because it is the default and saying it specifies nothing.

  `Component: Button` therefore stays banned, and so does every trait annotation, but for distinct reasons the file now separates: a trait tells the developer to write a modifier onto a control that already has it, while naming a control tells them to use the native control, from which the trait, the value and the adjustable behaviour all arrive. The section is retitled from "Why there is no `Component:` key" to "Control types — name everything that is not a button", and self-check step 7 is inverted: it previously asked whether any annotation named a control type and told the reader to delete it, and now asks whether every non-button control *has* been named.

  Also in the same pass: **where a required marker appears beside a label, the input is annotated `Required`.** An earlier attempt put `Name: Required` on the asterisk itself, which treats a text character as an image; and the first correction only said the marker was a content problem. The state belongs on the control, exactly as an error does — the field announces it, and the marker character is left alone.

- **Links are annotated — a second bounded exception to the `Component:` removal.** The removal sent every control-type mismatch to the design on the grounds that a design *can* express the right component. Links are the case where that is false, and the reason is statistical: a native iOS app is almost entirely buttons, so a developer's default reading of any tappable element is *button*, and nothing in a design distinguishes the two — blue text, a row, a chevron look identical either way. Getting it backwards is a WCAG 4.1.2 defect.

  Previously the file named the `Button` vs `Link` distinction as "a genuine WCAG 4.1.2 defect" and then said "the fix is the right component, not a note naming one" — which left a real defect with no route to being communicated. Links now get annotated, and the annotation is **the word alone**: `Link`, or `Inline links` for spans inside a text block. Why it is a link — that it leaves the app, opens a URL, dials a number — is the reasoning behind the annotation rather than the annotation itself. A developer handed `Link` builds a link; one handed `Link — leaves the app` builds the same link and reads a clause that changed nothing.

  The strongest form of the argument is an **inline link inside a text span**, which cannot be a component in Figma at all, so the design has no way to express it even in principle. A reader sees coloured underlined text and cannot tell whether those spans are links or styling. `Inline links — both styled spans are links, each individually focusable.`

  The carve-out is bounded by the same test as the disclosure one: **can the design express the choice?** A row styled like a list item can be a Button component, so that stays a design fix. A link cannot be told from a button by looking, so it is annotated. Two named exceptions now share one test, rather than each eroding the rule separately.

- **iOS has no radio button or checkbox — both added to the banned vocabulary.** The `Group: contain` rule told the annotator to use it for "radio-style choices" without ever saying that iOS has no radio control, and neither `radio` nor `checkbox` appeared in the banned-vocabulary table despite both being web and Android terms. An annotator could therefore write `radio group` in an iOS annotation while following the file exactly.

  Single-select on iOS is an inline **picker**, and the chosen row is marked with a **checkmark**; a filled circle is a web and Android convention. On/off is a **Toggle**, not a checkbox. Two rows added to the table, taking it to 22.

  The `Group: contain` rule now also flags that single-select is the same conditional as a disclosure — a native picker announces each row's selected state for free, custom rows announce nothing — so both routes get stated, and that filled-circle radios in a design are a pattern to raise with the designer rather than something to annotate.

- **An inconclusive design-system check now counts as a failed check.** The exemption's second limit already said "if you did not check, annotate", and a blind run demonstrated the gap that wording leaves: it *did* check, found the answer inconclusive, said so explicitly — "I could not directly confirm a 'decorative' flag is actually set on the component, because the Figma MCP read tools don't expose that attribute" — and then declined to annotate anyway. The `+` glyph on an action row and the chevrons on every list row went unannotated on that reasoning.

  The inference it used is the specific trap: a Code Connect mapping that lists no property for a thing tells you the property is absent, not that the component handles the thing. "No chevron parameter, so it must manage the chevron internally" reaches the same conclusion as a real verification while resting on nothing — and the identical inference reaches the *wrong* conclusion just as readily, because a component with no property for something very often simply does not do it.

  The rule now states that an inconclusive check puts you in the did-not-check case, that reaching the right answer by inference does not count, and that "so it must be handled upstream" is the phrase to treat as the signal to annotate instead. Worth noting the run's own epistemic hygiene was good — it separated verified from inferred without being asked — and the rule still let it act on the inference.

- **The repeating-instance rule put its condition in the headline, after a blind run collapsed two- and three-row lists.** The many-versus-few condition was already written, correctly and explicitly — but as the *third* sub-paragraph beneath a bullet whose headline read "Annotate a repeating component once… annotate the first instance, then write `Applies to all N instances.` **Never annotate every row.**" A reader takes the headline, and that last sentence actively instructs against what the qualifier requires for two or three rows.

  Two blind runs collapsed small repetitions in a row — three switches on one screen, then a two-row and a three-row list on another — with the self-check step stating the condition correctly both times and failing to catch it. The condition now leads the bullet, "Never annotate every row" is gone, and the restatement three paragraphs down is deleted as redundant.

  Third instance of the same pattern recorded today, and the clearest: **a correct qualifier beneath an unconditional headline is read as the headline.** The earlier two were a prohibition filed in a section the reader was not standing in, and a rule stated in one direction with the other left open.

- **Read the file end to end for the first time since the day's changes, and fixed twelve places where it contradicted itself.** It grew from 663 to 911 lines across 40 commits, almost all of it new rules written in reaction to a specific annotation error, and none of it read in sequence afterwards. Every contradiction below had been invisible because each rule was correct where it was written and wrong only against something elsewhere.

  **The closed set forbade forms the file requires.** "Use **only** these keys" sat above a nine-row table, while the rules elsewhere mandate a bare control name (`Link`, `Switch`, `Picker`…), `Decorative — hidden.` and `Required` — none of which are keys. The table intro now names those three as legitimate non-keyed forms, alongside the two sub-keys, so the closed set is actually closed.

  **Principle 3's title and opening were stale.** "The bare minimum is images and decorative elements" and "the irreducible set is just two things" predate control naming, input-label association, `Page title` and per-heading levels. The floor is now six things, stated as such, and the principle is retitled to what it actually covers: the image-and-glyph decision.

  **Principle 5 listed control types among what the design specifies** — directly contradicted by the rule that a switch drawn as a pill and a button drawn as a pill are the same picture.

  **Principle 2's title asserted unconditionally** what its own body makes conditional, so a reader skimming headings got the opposite of the rule.

  **Three places still promised an alt-text field** that Principle 2 proves does not exist, including the self-check step that tells you to move a name into one.

  **And three self-check steps would have reproduced errors corrected hours earlier**: "every repeated component — annotated once with `Applies to all N`" contradicted the many-versus-few rule; "every badge, star rating, stepper and expandable — does it have a `Value:`" would put a value on a stepper whose number is visible and on a disclosure that announces its own state; and the modal step asked for focus annotations without the caveat that you cannot know a control opens a sheet unless the design shows it.

  Step 8 had also swollen to five distinct checks in one numbered item — informative images, decorative glyphs, status glyphs, link glyphs and combine's child text — which is the shape a reader skims. Split into four, taking the self-check from 22 steps to 25.

  Worth recording as the lesson: **a rule added reactively is correct about its own case and silent about its neighbours.** Forty commits of locally-correct edits produced twelve global contradictions, and no amount of care per commit would have caught them — only reading the whole thing in order did.

- **Headings are always annotated individually, and collapsing a repetition is for many rows rather than a few.** Blind-testing the skill against a real screen surfaced both halves of this. The repeating-component rule said to annotate the first instance and write `Applies to all N instances.`, which an unaided run applied to four section headings sharing one heading component — collapsing them into a single note that listed the other three by their visible text. They are four distinct semantic elements, each carrying its own level, and a reviewer reading the third card must see that level on that card rather than infer it from a note two cards above. Listing them by string is also the visible text retyped, and drifts the moment a heading is reworded.

  The rule now covers repeated instances carrying the **same** annotation, not every instance of a shared component, and states that headings are annotated individually whatever the count.

  It also bounds the collapsing itself: it is for identical repetition at a count high enough that per-row notes would bury everything else — a twelve-row list, a twenty-item grid. With two or three repeated rows, each is annotated, because the note then sits on the element it governs with no `Applies to all` indirection for a reader to resolve. No threshold number is given, for the same reason Rule 0 carries no quota: the judgement is whether the repeated notes would carry information or fill space.

  Separately, `Group:` was added to the list of things the design-system exemption never covers. Whether a row combines into one stop or contains individually focusable children depends on what *this* screen puts inside it — the same list-row component needs `combine` holding a name and subtitle, and `contain` when it also holds a stepper or a second action — so the component cannot own that decision.

- **`Group: combine` is never annotated on a control — the control already combines its own content.** A `Button` wrapping an icon and a label is a single accessibility element by default, and so is a disclosure, a toggle, a link, a segmented control. Annotating combine on any of them specifies a platform default, which gate question 3 already rules out — but the `Group:` rules never said so, describing combine only as "merge several layers into one VoiceOver stop" with a card and an icon-plus-text as the examples.

  The omission produced an inconsistency inside a single screen: the showcase's pill-shaped "Place order" button was deliberately left unannotated because a `Button` is already one stop, while the disclosure row directly below it was given `Group: combine` for content a disclosure or button would have combined for free.

  The rule now gives the test as one question — **is this element a control?** If it is, the combining is free. `Group: combine` is for containers that are *not* controls: a card of sibling text layers that should read as one stop, a row whose status glyph and message belong together, an icon and caption that mean one thing. That cleanly separates the legitimate uses already in play (an error row of glyph plus message, an action row whose plus and label are siblings in a plain frame) from the redundant ones.

- **The disclosure conditional stated: a native `DisclosureGroup` needs no annotation, a custom row needs a `Value:`.** The `Value:` rules listed "a collapsed/expanded state" among the things to annotate without noting that the native control supplies it for free. An annotator following the rule would therefore annotate a platform default on any design using a `DisclosureGroup` — the same class of error as the file's old claim that a `TextField` names itself, inverted.

  A native `DisclosureGroup` carries the button trait *and* announces collapsed/expanded. A custom row built from a frame, a label and a chevron provides neither. The two are pixel-identical in a design, which makes this unresolvable by looking — so the rule says **ask**, treating it as the same situation as behaviour the design does not show.

  On how to write it, the rule draws a line the file had not drawn before: **a condition the developer controls may be stated; a condition about the design may not.** A first pass banned all conditionals, which was too absolute. "If the control is custom" is resolvable by the person reading it, because *the developer chooses the control* — unlike `.button (if tappable)`, which asks them to guess a fact only the designer knows and which the annotator should have asked about instead of passing the uncertainty along. That distinction is what separates a usable conditional from the hedging this file rejects elsewhere.

  The annotation names **both routes and what each requires**, so the developer can act on whichever they build: `Native accordion (disclosure group): no trait or value needed. If a custom control: use a Button, with Value: "Collapsed" / "Expanded".` Written as control *categories* — "accordion", "disclosure group", "Button" — not SwiftUI types, since `DisclosureGroup` in an annotation is API and Principle 8 still forbids that.

  This reinstates a control type inside an annotation, which the `Component:` removal otherwise rules out, so the carve-out is bounded by a stated test rather than left to erode that rule. A disclosure differs on three counts: the design cannot show which of the two it is, the **developer** chooses, and the accessibility consequences of the choice are not the same. The test is one question — **can the design express the choice?** If it can, fix the design and annotate nothing; if it cannot and the developer resolves it, state both paths. Without that test written down, the two rules would quietly contradict each other.

  Where the control is custom, the missing *button* behaviour is routed to the design rather than the annotation, per the removal of the `Component:` key.

- **The outside-label rule generalised from text inputs to any control, and the visible-value trap made concrete.** The label-association rule added moments earlier was written input-shaped — "every input needs a visible label" — when the gap it describes is not about inputs at all. It is about any control whose visible label is a *separate layer* rather than its own content: a `Text` above a `TextField`, an item name above a stepper, a caption beside a slider, a heading above a rating control. `Button("Refill")` and `Toggle("Notifications")` name themselves because the text is part of the control; none of those others do, and iOS has no `<label for>` to connect them.

  Found by annotating a quantity stepper. The stepper drew `Value: quantity 2, adjustable from 1 to 5` — restating a number printed on screen, which the `Value:` rules already forbid ("do not annotate a value that is already the control's visible text") — while the thing it actually needed went unwritten: a bare `− 2 +` has no label of its own, and its name has to come from the item name above it.

  So the rule now reads as the general case with text inputs as the common instance, keeping the placeholder sub-rule. And the `Value:` prohibition now names the trap concretely — a stepper showing `2`, a counter, a price, a quantity beside its label — and points at the outside-label rule for what the control usually needs instead.

- **Never annotate behaviour the design does not show.** The file listed "a non-obvious gesture (long press, swipe-to-action, drag, context menu) and its non-gesture alternative" among the things invisible in a static design and therefore worth annotating — without ever saying how an annotator is supposed to *know* the gesture exists. `Hint:`, `Focus:`, `Announce:` and gesture alternatives all describe **runtime behaviour**, and a static frame shows none of it: nothing in a drawing says a row swipes, a button opens a sheet, a count updates in place, or an error appears on submit.

  The failure mode is not a missing annotation but a fabricated one. Annotating an invented swipe produces a note a developer may actually build — a gesture nobody designed, with an accessibility alternative for a feature that does not exist. That is confidently wrong and it creates work, which is worse than silence. It happened while building the showcase screen: a swipe-to-remove `Hint:` and gesture alternative were written onto an item row that has no swipe behaviour anywhere in the design, purely so the screen would demonstrate the `Hint:` key.

  The rule now says: if you did not see it, you do not know it — **ask**. A handoff that states behaviour is one you can annotate; a handoff that does not is one where those three keys are unreachable, and saying so is the correct output rather than a gap to fill. Where the design *does* show the behaviour — a swipe-revealed state drawn as its own frame, a sheet drawn beside the screen that opens it — annotate it, because then you are reading the design instead of guessing. Self-check step 11 now asks whether the design actually showed the gesture.

- **Principle 3 now shows the decorative annotation's actual text, which it never did.** Three consecutive blind runs each wrote a sentence of justification onto a decorative marking — "the heading and body text already state the purpose; the illustration adds no information" — despite the instruction-not-reasoning rule forbidding exactly that. The rule was not landing, and the reason was structural: Principle 3 said to "hide them from VoiceOver and give them no name" and **never showed the annotation text**. With no canonical form anywhere near where the decision is made, a reader writes prose because nothing demonstrates the alternative.

  The form is now stated where the decision happens — `Decorative — hidden.` — with the prohibition attached. A decorative marking is the one annotation with definitionally nothing to say, so a sentence of justification on it is self-contradicting: the reasoning that led to the decision is working, not specification.

  Worth recording as a pattern rather than a one-off: a prohibition stated in one section does not reach a decision made in another. The visible-text rule had the same failure a few commits earlier, sitting under `Group: combine` while the decorative decision was being made from Principle 3's examples. Rules need to live where the reader is standing when they need them.

- **An annotation carries the instruction, not the reasoning.** Rule 0 caps nothing about length, and the file's only guidance was "most annotations are one or two lines. If yours routinely runs to five keys, re-read the gate" — which measures keys, not words. So a set could sit comfortably inside the bare-minimum rule while being unreadable, and repeatedly did: three adjacent nav icons each carrying the same three-line rationale, a fourteen-line screen block, an input annotation explaining iOS view hierarchy on every field.

  It is the clutter Rule 0 exists to prevent, arriving by a different route: the number of annotations stays low while the amount to read does not. A reviewer facing a paragraph per element stops reading just as surely as one facing forty notes, and in Dev Mode a long annotation renders as a card large enough to cover the design it describes — observed directly on this file.

  The rule now states that a reason needed to make an instruction intelligible gets **one short clause**, and anything longer belongs in this file instead, where it is read once rather than on every element. With a corollary that closes the loop with the repeating-component rule: **if the same reason appears on more than one annotation, it is a rule and not a note** — state it once at the design-system level and delete the copies.

- **Inputs now require a visible label, and the label-to-field association is a mandatory annotation.** Three statements in the file were wrong in the same direction, all of them telling the annotator that text inputs name themselves.

  Principle 1 listed "`TextField` with a visible label" among the controls that "take their accessible name from their visible content". The gate's third question listed "a `TextField` its placeholder-to-label relationship" among the free platform defaults and said not to annotate it. And a first attempt at fixing this only narrowed the claim to a `TextField` *with a persistent visible label*, which is still false.

  **None of it is a default.** A `Button("Refill")` or `Toggle("Notifications")` names itself because the text *is* part of the control. A label above a `TextField` is a **separate view**, and iOS has no `<label for>` — nothing connects the two unless the developer does it. To a sighted user the pairing is obvious from the layout; to VoiceOver the field is simply unnamed. So the association is genuinely invisible in the design, which is exactly the thing an annotation is for.

  Two mandatory halves now sit under `Name:`. First, **a placeholder is not a label** — the label vanishes the instant the user types, a 3.3.2 failure affecting every user, and the fix is the design rather than an annotation working around it. Second, **every input carries the association annotation**, pointing at the visible label rather than retyping its string so the name cannot drift when the label is reworded.

  This is one of the few annotations that applies to *every* instance of a control type rather than to exceptions, and the rule says why that is not a contradiction of Rule 0: the gap is in the platform rather than in a particular design, so it is present every time and omitting it always causes a nameable defect.

  The showcase screen's promo field was changed to match — a persistent visible `Promo code` label above it, and the field holding the code the user actually typed, so the error state is coherent rather than relying on a placeholder that would already have disappeared.

- **Principle 1's "generic label" case rewritten: a lone generic verb counts, not only a repeated one.** All three examples the rule offered were repetitions — a column of "Edit" buttons, twelve "Refill" buttons, a list of "Learn more" links — which reads as though the defect requires duplication. It does not. `Apply` beside a promo field and `Change` beside a saved card each appear once on a screen and are each ambiguous in the swipe order, because VoiceOver hands the user the control without the field or row sitting next to it: they hear "Apply, button" and cannot tell what is being applied.

  The rule now separates the two cases, names the common offenders (`Apply`, `Change`, `Save`, `Add`, `Remove`, `Edit`, `View`, `Update`, `Select`, `Learn more`, `Continue`), and states the test: **read the label on its own with the rest of the screen covered.** It also says why this case is the easiest to miss — a generic label always looks correct in the design, because the person reviewing it is looking straight at the context the label lacks.

  Self-check step 4 only ever ran in one direction: delete `Name:` annotations that restate visible text. Nothing asked the inverse — whether a control with a generic label is missing a name it needs. Those are the same rule read in opposite directions, and an annotation set can pass the first pass while failing the second completely, which is what happened on the showcase screen. Step 4 now runs both ways.

- **Status and security glyphs named as the decorative-vs-informative trap.** Principle 3 already carried the correct test — "ask what a sighted user loses if it disappears; nothing lost means decorative" — but it sits as the closing bullet after a list of six decorative examples, one of which is "an icon that duplicates the text beside it". A lock beside "Visa ···· 4242" pattern-matches to that example and fails the test: nothing in the visible text says **secure**, so a sighted user loses real information and the glyph needs a `Name:`. A chevron on the same row, same size and position, loses nothing. The rule was right and skimmable; the list invited the error.

  Added the trap explicitly for locks, shields, warning triangles, checkmarks, info circles and badge dots, and extended self-check step 8 to run the test on each of them by name.

  The change also adds a rule the file did not have: **a status icon that stands outside a control must be named, never hidden.** A warning triangle beside an error message, a success tick beside a confirmation, an info glyph beside a notice. Each is doing two jobs for every sighted user — it is the **non-colour indicator** a colour-blind user depends on when red text is the only other signal, which is why 1.4.1 Use of Color put it there, and it is what draws the eye to the message at all. Hiding one gives sighted users information VoiceOver users never receive, which is a 1.1.1 Non-text Content failure. It gets a `Name:` — `Name: Error` — and stays a VoiceOver stop.

  The rule states the **complete** spec rather than just the icon's half, because the icon alone leaves a worse result: a `Name:` on the icon plus `Group: combine` on the row holding the icon and the message, so VoiceOver announces "Error, that code expired on Feb 28" as one element instead of making the user swipe twice for one message. This works because combining concatenates each child's accessible *name*, not merely its raw text, so the icon's `Name:` is what makes the announcement lead with the condition. The rule also says explicitly that nothing goes on the field itself — the association is already in the `Announce:` line, and a third copy on the field's value would have VoiceOver read the error twice.

  The tempting counter-argument is explicitly rejected: the nearby text does not cover it. "That code expired on Feb 28" communicates a problem but never says *error*, and a user swiping the screen can reach that message without ever focusing the field whose value carries the state. The icon is the only element that names the condition.

  One exception survives, and it is the case the file already had right: a state glyph **inside** the control whose state it shows — a checkmark on a selected row where the row announces `Value: Selected`. There the glyph is redundant with the element the user actually lands on. That gives the general test: does the state reach VoiceOver through the thing the user focuses? Inside a control it does; in a message beside a field it does not.

  And a point worth stating once: **hiding from VoiceOver never means removing from the design.** A status glyph is frequently the non-colour indicator that satisfies 1.4.1 Use of Color — the thing that stops red text being the only signal of an error. It stays on screen; it just is not a separate VoiceOver stop.

- **`Group: contain` no longer quotes a group name — it points at the visible heading.** The rule's own example was `Group: contain, name "Delivery method"`, and following it on a screen whose section heading reads **Delivery** produced an annotation naming a string that appears nowhere in the design. That is Principle 1's drift problem at container level, and the file taught it: the example invented a name, so an annotation written from the example invented one too.

  A group that needs a name almost always already has one on screen — the section heading directly above it. The grammar now points at that element instead of restating it, so the developer references the same string constant that renders the heading and the group name cannot drift when the heading is reworded. Two candidate names with no stated authority is worse than one.

  Where a group has **no** visible label, that is itself the finding: either the design needs a heading, or the annotator is about to invent content, which is a design decision rather than an annotation. The banned-vocabulary row for `<fieldset>` / `<legend>` and the SwiftUI modifier row were updated to match — the modifier row now says to pass the same string constant that renders the heading, never a second literal.

  Fixing this surfaced the same error one example further down: the card example read `Group: combine` *and* `Name: Atorvastatin 20mg, ready for pickup, CVS Main St`. Since combine concatenates child text, that `Name:` restated what combining already produces. Removed.

- **`Page title` promoted to a real annotation key, resolving a contradiction the file already contained.** `Page title` appeared in the WCAG criterion table (2.4.2) and in the SwiftUI modifier table (`.navigationTitle("…")`), but it was not one of the closed annotation types, and the fact-ownership table said to write it **nowhere** — "the navigation title is visible text and SwiftUI derives it". Three places disagreed about whether the key existed.

  It should, and the reason is specific. Most visible text needs no annotation because the platform derives the accessible name from it. A navigation title is different: the design cannot show the difference between a real navigation title and a `Text` dropped into a custom header. The two are pixel-identical and behave nothing alike. A real navigation title carries WCAG 2.4.2 Page Titled, **the header trait applied automatically by iOS** so VoiceOver announces "Caregiving, heading", and an entry in the Rotor's Headings list. A `Text` in a bar carries none of them and fails silently. So the gate is satisfied — omitting the annotation causes a nameable defect — and what is being specified is the mechanism, not the string.

  The annotation is therefore `Page title` with **no string restated**, since the text is visible in the design and only the mechanism is invisible.

  The new per-type section also closes the trap this opens: **never write `Heading:` on a page title and never annotate a heading trait on it.** iOS applies the header trait to the navigation bar title itself, so `Heading: 1` on top of it doubles the announcement and, worse, invites a developer to build a trait-decorated `Text` instead of a navigation title — trading 2.4.2 away for an announcement that sounds identical. The heading behaviour is a consequence of being the page title, not something to specify. The closed set returns to nine types.

  Noted while checking whether the title could live in a properties field instead: the H100 top-nav component set exposes only `Screen type` and `Platform`, both variants, and **no `Title` text property** — the title is a raw text override on a layer inside the instance. So it is not structured data, and nothing in the file marks that layer as the page title. Adding a `Title` TEXT property to the nav component would fix that at the design-system level, the same shape as the `A11y name` conclusion, but it does not change the annotation.

- **Principle 2 corrected on two counts: the field it told you to use does not exist, and its preference was stated without the condition it depends on.**

  It instructed the annotator to "select the image and type the alt text into its description/alt-text property". There is no such field. Figma Design exposes no per-layer accessible-name field: `description` exists only on a `COMPONENT` or `COMPONENT_SET`, a plain frame or vector does not have it, and a component description is shared by every instance so it cannot carry three different names for three icon buttons. The field has to be **created** — a TEXT component property on the component, verified to appear per instance in the properties panel with the value on that instance. The order of preference is now name it in the component (an icon variant that knows its own name) → set a property on the instance → write an annotation.

  The second correction matters more. The principle argued properties beat callouts because they are structured data that travels with the layer — both true, and both about tools. It never asked whether a *developer* will find one. A property has no badge, no filter, and nothing pointing at it; it is discoverable only by selecting that exact layer and scanning a panel there was no reason to open. An annotation announces itself and Dev Mode can filter to it. So the preference is conditional: it holds when the design system documents the convention, or when Code Connect renders the property into the code the developer is shown. **Where neither is true, the annotation is correct** — a property nobody reads is worse than a callout everyone reads, and the unconditional version of this principle ships an unnamed icon button with its name in a field no one opened.

  The principle also now prohibits doing both for the same value, which had been left open. Two copies of one string drift, and that is the discrepancy Principle 1 exists to prevent.

  On the Code Connect escape hatch, checked against the Anatomy library rather than assumed: it is configured, and the SwiftUI mappings are **simple mappings** (`hasTemplate: false`) that name `StatusBadgeView` and its source file without rendering a snippet. Only the SVG icon mappings carry templates, and those emit React. A simple mapping cannot put an accessible name in the Code panel, so the principle now says the second condition requires a *templated* mapping and to verify which kind the library has.

- **The `Component:` key removed; the closed set is now eight types, not nine.** The key existed for the case where "the design misleads about which control this is" — a row that acts as a button, text that navigates but does not look tappable, a custom control imitating a native one.

  Every one of those is a design defect, and `Component: Button` documents it rather than fixing it. An element that behaves as a button should **be** a button in the design: the Button component, the Link component, the disabled variant. Then there is nothing to annotate. The file already specified the order as fix the component → set the property → write a callout, and for control types the first step is always available — so the key contradicted the file's own order of preference, and the per-type section said as much in its first bullet ("Best of all: fix it in the design and annotate nothing") while spending four more bullets on how to write the annotation anyway.

  A component mismatch is now **design feedback, not an annotation.** The section is replaced by "Why there is no `Component:` key", which keeps the whole anti-trait argument — a trait written as iOS API gets implemented as iOS API, on a control that already had it — and keeps the three mismatches worth raising with a designer, because each is a real defect: `Button` vs `Link` (a 4.1.2 failure, and the two are visually identical in a design), a control drawn greyed out that needs the disabled variant, and a hand-drawn control imitating a native one. `Component: Button` is added to the never-annotate list alongside traits.

  Removed from the types table, the `Key: value` example, the banned-vocabulary table's two right-hand columns, the modal-sheet rule (a sheet that must trap VoiceOver is a `Focus:` concern), the worked example's fourth callout, the WCAG criterion table's 4.1.2 row, four rows of the SwiftUI modifier table, the frontmatter description, and self-check steps 6 and 7 — step 7 now asks whether any annotation names a control type at all.

  Noted while making the change: the H100 Caregiving design already uses a `list-row button` component for its add-a-person row. The design had made the component choice correctly, and the `Component: Button` annotation written against it during this comparison was an artifact of the reconstruction using a plain frame — not a finding about the design. Which is the argument for deleting the key, observed in the wild.

- **Dynamic Type is no longer annotated at all — it is a design responsibility.** The file previously listed "reflow intent where a layout would break at large text sizes" among the things invisible in a static design and therefore worth annotating, and told the annotator to specify what must not happen: no truncation, no fixed heights, no line limits.

  That note asks a developer to achieve an outcome nobody has designed. Every decision about what moves, wraps, or stacks at AX5 is left to them at build time, which is exactly the judgement a designer is for. A layout that cannot survive the largest accessibility text size is a **missing design**, not a missing annotation — the answer is to produce the large-text variant and hand over both frames, and a designer may legitimately need several, one of them at the largest size. `text may truncate` was already on the unactionable list; `no truncation, no fixed heights` is the same failure stated as an instruction instead of an observation.

  Removed from the annotate list, the where-each-fact-goes table, the frame-level exception, the worked example's card annotation, the WCAG criterion table (1.4.4 / 1.4.10 no longer map to any annotation) and the SwiftUI modifier table. Added to the never-annotate list. The guidance bullet is retained but inverted: it now explains why the annotation is wrong rather than how to write it.

- **The `Group:` rules never said that `combine` concatenates child text, so an annotation written against them announced an initials avatar ahead of the name.** The section described `combine` as merging layers into "one VoiceOver stop with one name" and, in its worked card example, supplied an explicit `Name:` alongside it — which together imply the annotator provides the name. In fact the default announcement is every child's text run together in source order, which is why combining usually needs no `Name:` at all, and why any redundant text child is read *first*.

  The case that exposed it: a person row of initials avatar + name + date of birth. Combined, it announces the initials before the name, and nothing in the file warned that it would. The rule now states the concatenation behaviour, and adds the check — read the child text in order and ask what the concatenation actually says — as part of self-check step 8.

  The rule stops at stating the behaviour, and explicitly does **not** tell the annotator to hide redundant text children. A first pass at this change did, and that was wrong: visible text is on the screen, so it is read by design, and hiding it desynchronises what a low-vision user sees from what they hear — someone using Zoom with VoiceOver, or reading along while listening. That is a real cost against a saving of two syllables. Redundancy is not a defect, and deciding a visible string is surplus is a content judgement rather than an annotation. "LL, Lucas Lee, born March 21 2016" leads with redundant initials and is still correct, still unique, and still contains the visible label. Where a concatenation genuinely does not work, the question is whether the component should change, not what note to add.

  Finally, the rule now prohibits writing out what the combination will announce. Spelling out "announces 'Lucas Lee, born March 21 2016' as one stop" is the visible text retyped, carrying every drift risk Principle 1 describes — `Group: combine` plus a correctly hidden child is the entire specification.

- **The screen-level block removed; every fact now lives on the element it is about.** The section prescribing one collected note per frame is replaced by a table assigning each screen-wide fact an owner, and the worked example no longer shows a block.

  The block failed three ways. In Dev Mode it renders as one oversized card laid over the design, so the reviewer can read neither — observed directly on a real file, where a fourteen-line block covered the screen it described. It also forces the reviewer to hold a list in their head and map it back onto layers by eye, which is the same association problem Principle 2 exists to solve, one level up. And because it was the one place no single element had to answer for, it filled with compliance statements: "contrast verified", "all targets pass", "portrait and landscape supported", "no motion on this screen". None of those name a defect, and the gate already forbade every one of them — the block was the loophole that let them back in.

  Redistribution: heading levels go on each heading element, as the component's `level` property where heading components are used; Dynamic Type reflow intent goes on the element that must reflow; contrast and target size go on the failing element only; motion goes on the element that animates. Page title, orientation, and "accessibility per component spec" are now written nowhere. The frame remains annotatable for the rare fact that is genuinely screen-wide *and* genuinely a defect — an orientation lock failing 1.3.4 — with the note that both such cases are things to fix in the design rather than document.

  `Uses DS/Button — accessibility per component spec` is called out as the specific phrasing to stop writing: it reads like a specification and contains no instruction a developer can act on. If a component's accessibility is specified, say nothing; if it is not, the fix belongs in the component.

  Fixing the worked example surfaced one more self-inconsistency: its correct annotation set included `Order: default is correct. No override.` — an annotation of the default reading order, which Principle 4 and the never-annotate list both prohibit. Removed. The example now shows 5 properties and 5 annotations where it previously showed 4 properties, 5 callouts and a block.

- **Rule 0's hard ceiling of 10 callouts replaced with the bare-minimum rule it was approximating.** The ceiling was the wrong instrument and failed in both directions. "Delete until you are under it" makes a correct annotation exactly as deletable as a redundant one — the gesture alternative that prevents a 2.1.1 failure goes just as readily as a restated visible label, because the only instruction is to reach a number. And a stated allowance of ten reads as room to fill on a screen that needed two.

  Both errors come from letting a count stand in for the gate. The gate is the actual rule: would omitting this annotation cause a real defect you can name? Applied honestly, together with the four never-annotate principles that remove whole categories before anything is tallied, it produces the small set the ceiling was trying to force — without ever deleting something correct to hit a quota.

  The observation that most screens land at three to six callouts is kept, reframed as an observation rather than a target or a limit: a forty-row settings screen may legitimately need more, and a confirmation screen may need none. Volume is retained as a *symptom* — a large set almost always means the gate was applied loosely — but the instruction is now to re-run the gate on every annotation and name the defect each prevents, not to delete down to a number. The structural limits are untouched, because none of them was numeric: one callout per element, one callout one element, a repeating component annotated once, a design-system component annotated zero times.

  Nine downstream references assumed the quota and were rewritten, including the self-check's first step ("Count them. Over 10 per screen? Delete down."), the frontmatter description, and four places describing properties-panel values as "costing nothing against the budget" — which now say what they actually are: the design specifying itself, rather than a note competing for the reviewer's attention.

- **44pt was used as the touch-target pass/fail threshold, which manufactures failures.** The file already stated the rule correctly in one place — "24×24pt is the WCAG 2.2 AA floor (2.5.8); 44×44pt is Apple's guidance" — and then used 44 as the threshold everywhere else: in the never-annotate list ("already ≥ 44pt"), in both worked-example screen blocks, and in the SwiftUI modifier table (`.frame(minWidth: 44, minHeight: 44)`).

  The consequence is a reported defect that is not one. 24×24pt is 2.5.8 Target Size (Minimum) at AA; 44×44pt is Apple's HIG recommendation and, separately, WCAG 2.5.5 Target Size (Enhanced) at AAA. A 32pt control conforms to AA. Under the old wording it would be annotated as a violation, which is the same manufactured-failure error the file warns about at length for visible-text labels — and the worked example demonstrated it directly, listing "the 32pt 'info' glyph" as a touch-target exception when 32pt passes. That example is the part people copy.

  24×24pt is now the threshold annotations are measured against, 44 is described as a recommendation never to be reported as a defect, and the worked example's exception is a 20pt glyph that actually fails. Where a team wants Apple's number across the board, the file now says that is a design-system conversation rather than a per-screen annotation.

- **Figma HTML-escapes annotation labels, so straight quotes and ampersands render as entities.** A `Name:` value typed with `"` shows the developer `&quot;` in the annotation card, and `&` shows `&amp;`. Found on a real annotation where a screen-level note rendered as `cg1.03 Add &amp; manage landing` and `Page title: &quot;Caregiving&quot;`. Documented alongside the category notes, with the instruction to use typographic quotes and the word "and" — this matters most for `Name:`, the key most likely to contain quotation marks.

- **The Accessibility annotation category was described as optional, so annotations were written uncategorised.** The file said a Dev Mode annotation is "optionally tagged with a category such as 'Accessibility'" — a parenthetical, inside a sentence about text formatting — while Principle 2 separately listed "use the layer's annotation category" among the properties to set. The two disagreed, the self-check had no step for it, and the optional reading is the one that wins: a full annotation pass written against this file produced eight notes with no category on any of them.

  It is not cosmetic. Dev Mode lets a developer **filter** annotations by category, so an uncategorised accessibility note still exists but is invisible to the person who went looking for it. Now stated as required, with a self-check step, taking the self-check to 22.

  Two operational facts added for anyone writing annotations programmatically, both of which cost real time to discover. Category IDs are **per file** — the same "Accessibility" category is a different ID in every file, so nothing can be hardcoded. And there is no API to enumerate them: `figma.root.annotationCategories` does not exist, and the only reliable way to obtain the ID is to read it off an annotation that already carries one. A file with no categorised annotation yet therefore needs one seeded by hand before a tool can match it, which is a genuine bootstrap problem for any automated pass.

## [a11y-check 0.7.0] - 2026-09-25

### a11y-check

#### Added

- **New rule `fixed-height-clips-text`** (`FixedHeightTextRule.swift`, warning, WCAG 1.4.4). Flags a text view pinned to an exact `.frame(height:)` that cannot fit its own text once Dynamic Type grows — one line of body text is roughly 22pt by default and roughly 53pt at the largest accessibility size, so `Text("Total").frame(height: 30)` reads fine as written and clips for anyone using large text. The fix is mechanical, so the rule ships an auto-fix that rewrites `height:` as `minHeight:`. Rule count 44 to 45; WCAG criteria unchanged at 24, since 1.4.4 was already covered.

  The scope was set by measurement rather than guesswork, because the question asked was whether this could be done without false positives. A first cut reported **ten findings on this repository, six of them on good examples** — notification badges, carousel page dots, and emoji arrow buttons. Two tightenings followed:

  - **A floor of 28pt.** Below that the view is chrome, not a text box: a badge or a page dot holds at most a digit or a glyph, and one line of text does not fit in 24pt at any size. A small height says "decoration", not "text container that forgot to grow".
  - **A Button must actually render prose.** `Button { Rectangle() }` is a page indicator and grows with nothing; `Button("⬅️")` is a glyph used as an icon. Only a `Text` in the label or a title containing a letter or digit counts.

  Together those took the repository from ten findings to **zero**, while a synthetic probe confirms the real pattern is still caught at 30, 40, and 44pt. It also skips `minHeight`/`maxHeight`, `.infinity`, heights of 60pt and above, chains with `.minimumScaleFactor`, and non-text views. Warning rather than error, because static analysis cannot distinguish a short string in an adequate box from one that clips.

  Adding `minimumScaleFactor` to `ModifierCollector.trackedModifiers` was required for the exemption to work — the same allowlist trap that made the `buttonStyle` check silently match nothing in 0.5.1, caught this time by testing the exemption rather than assuming it.

## [a11y-check 0.6.0] - 2026-09-25

### a11y-check

#### Added

- **`fixed-font-size` now covers custom typefaces and `UIFont`.** Prompted by comparing the rule set against the [Axiom accessibility-auditor](https://github.com/CharlesWiltgen/Axiom) agent, which names custom font scaling as its own detection category. The rule caught `.font(.system(size: N))` but silently passed `.font(.custom("Helvetica", size: 17))` and `.font(Font(UIFont(name:size:)))` — arguably the worse defects, since a custom typeface at a fixed size never scales at all, whereas `.system(size:)` at least tracks the system font. It now flags a custom font without a `relativeTo:` text style, and a `UIFont` built at an explicit size. `.font(.custom("Name", size: 17, relativeTo: .body))`, `UIFont.preferredFont(forTextStyle:)`, and anything already wrapped in `UIFontMetrics` are exempt. The repository's own `DynamicType.md` already taught `relativeTo:`, so the documentation and the tool had been out of step. Adds zero findings to this repository, which uses no custom fonts — verified before shipping.

## [a11y-check 0.5.2] - 2026-09-25

Applies the "explicit backdrop" reasoning from 0.5.1 to `hardcoded-color`, which had been left inconsistent with the contrast rule.

### a11y-check

#### Fixed

- **`hardcoded-color` no longer warns about a foreground painted over a deliberate backdrop.** 0.5.1 taught the contrast rule that an explicit background means "do not assume", but left this rule reporting the same code. It warned on all four production patterns: white text over a `LinearGradient`, over `.ultraThinMaterial`, on a `.buttonStyle(.borderedProminent)` button, and on a child whose background sits on the enclosing `Button`. A backdrop now counts whether or not it is a colour this rule can read, and whether it is on the view's own chain or any enclosing view — because the rule's complaint is "may not adapt to Dark Mode", and that is simply the wrong complaint once the developer has pinned what sits behind the text. An appearance-*following* surface such as `Color(.systemBackground)` still does not count, on an ancestor as well as on the view itself, since that is precisely the case where a fixed text colour disappears.

  `.ultraThinMaterial` is deliberately included even though it does adapt. Contrast over a material is genuinely unpredictable, but that is a different concern from Dark Mode adaptation and is not worth making badly here.

  Verified against a six-case production probe: it now reports only the two true positives, `4.0:1` white on `Color.blue` and `3.3:1` `.gray` on the assumed background. `ContentView.swift` drops from two findings to one `info` advisory, and `DarkModeView` plus `ContrastView` still report all 15 of their intentional failures.

## [a11y-check 0.5.1] - 2026-09-25

Follow-up to 0.5.0, prompted by testing the colour rules against production-shaped SwiftUI rather than only this repository's self-contained examples. Two false positives turned up, both reporting an alarming `1.0:1` error on correct code.

### a11y-check

#### Changed

- **`assume_default_background` now defaults to `false`.** It was shipped on in 0.5.0 on the strength of this repository, which is the best case for it — small self-contained views, literal colours, no design system or `ButtonStyle` layer. In a production app the assumption is wrong often enough that a false `error` costs more than a miss, so it is now opt-in. This repository opts in via a new root `.a11ycheck.yml`, where the assumption holds and earns its keep. The two fixes below mean it is considerably safer when enabled.

#### Fixed

- **A background supplied by a style is no longer mistaken for no background.** `Button("Save") {}.foregroundColor(.white).buttonStyle(.borderedProminent)` has a fill and no `.background` modifier to inspect, so the rule assumed the system background and reported "1.0:1 white on white". The rule now treats `.buttonStyle(…)` other than `.plain` / `.borderless`, `.listRowBackground(…)`, and `.toolbarBackground(…)` — on the view or anything enclosing it — as an *unknown* background and skips, which is the safe direction for a linter. `.plain` still assumes, correctly, since it paints nothing. Required adding those three modifiers to `ModifierCollector.trackedModifiers`; the collector only records an allowlist, so the first attempt at this check silently matched nothing.
- **Backgrounds on enclosing non-container views are now found.** The ancestor walk consulted only `VStack`-style containers, so `Button { Text("x").foregroundColor(.white) }.background(Color.blue)` could not see the button's own background and fell through to the assumed one. It now considers every enclosing view, turning a bogus `1.0:1` into the real `4.0:1` finding. Siblings are still unreachable, since the walk only follows parent nodes.

## [a11y-check 0.5.0] - 2026-09-25

Tagged CLI release. Installed via `brew install --HEAD`, so these land for anyone who reinstalls.

### a11y-check

#### Added

- **`exclude_paths` now applies to explicit file arguments** (PR #27, thanks to [@danibachar](https://github.com/danibachar)). The patterns were only checked while walking a directory, so `a11y-check Sources/Generated/Auto.swift` analysed a file that `a11y-check Sources/` would skip — breaking CI that lints only changed files. Adds `shouldExclude(filePath:relativeTo:)`, which normalises the argument against the working directory so `./`-prefixed and absolute CI paths match the same relative-style globs.
- **A skip notice for excluded explicit files** (`A11yCheck.swift`). An excluded file previously produced no output at all, indistinguishable from a clean one. It now prints `note: skipping <path> — matches exclude_paths in .a11ycheck.yml`. Written to **stderr**, never stdout, because stdout carries the `--format json` / `sarif` / `html` payload — the same mistake the `--per-view` HTML corruption fix addressed. Verified that `--format json` output stays parseable with the notice present.
- **Colour rules now see through file-local constants** (`ColorConstantCollector.swift`, new). Storing a colour in a property is idiomatic SwiftUI, but `.foregroundColor(darkGreen)` gave the rules only the identifier, so both `color-contrast-insufficient` and `hardcoded-color` silently skipped the view. The collector records `let`/`var` declarations — and single-expression computed properties — whose initialiser is a colour, and both rules resolve one level of indirection through it, including `self.`-qualified references. This is the gap that mattered most in practice: every technique view in this repo declares colours as `private var darkGreen = Color(red:…)`, so a clean contrast score on those files meant "no parseable colour pair found" rather than "contrast verified".
- **Contrast is now checked against the system background when none is declared** (`ColorContrastRule.swift`). The rule previously required a background on the same chain or an ancestor container and bailed otherwise, which skipped the most common real failure — a fixed foreground colour over the default background, such as `.foregroundColor(.black)` being invisible in Dark Mode. When no background is found it now compares against white in light mode and black in dark. Controlled by the new `assume_default_background` option, default `true`; set it to `false` for text drawn over images, gradients, or materials where the assumption does not hold. Such diagnostics always say `assumed system background` so they can be told apart.
- **`Color(hue:saturation:brightness:)` now resolves for contrast maths** (`ColorParser.swift`), via a standard HSB to sRGB conversion with SwiftUI's 0–1 hue fraction and out-of-range hue wrapping. Previously an HSB colour on either side of a pair aborted the check.
- **`hardcoded-color` recognises the remaining inline forms**. It matched only `Color(red:` and `Color(uiColor:`, so `Color(white:)`, `Color(hue:)`, hex, `Color(.sRGB…)`, `Color(.displayP3…)`, `Color(cgColor:)`, `UIColor(...)`, and `#colorLiteral` were invisible.
- **CI: `a11y-check Unit Tests` workflow** (`.github/workflows/a11y-check-tests.yml`). Runs `swift test` for the a11y-check package on pull requests and pushes to main that touch `a11y-check/**`, with the SwiftPM build cached on `Package.resolved`. The repository previously had no automated test run for the CLI at all — PR #27 merged with **no checks reported** on its branch.

#### Changed

- **A named accent or a `colorScheme` ternary also pins a pair.** The first pass only recognised literal colours, so two false-positive classes survived on this repo's good examples: `.foregroundColor(.white).background(Color.blue)` and `.background(colorScheme == .dark ? Color(.systemRed) : darkRed)`. Both are now treated as self-contained — a named accent is a deliberate choice that the pair moves with, and a ternary counts when every branch counts, scanned at paren depth zero so labelled arguments inside `Color(red:green:blue:)` are not mistaken for the separator. Appearance-*following* colours are explicitly excluded: `.primary`, `.secondary`, `Color(.label)`, `Color(.systemBackground)` and friends never pin a pair, because `.foregroundColor(.black)` over a surface that flips to black is exactly the bug the rule exists to catch. Across the nine affected files this took good-example hits from 14 to 1, and that one is a legitimate advisory suggesting an asset catalog for a lone colour.
- **`hardcoded-color` pair detection resolves constants.** The first cut of the pair check compared raw modifier arguments, so `.background(darkRed)` read as an unknown identifier and the pair was missed — which meant the badge fixed in `TabsView.swift` was still reported. It now resolves through file-local constants the same way the rest of the rule does.
- **`hardcoded-color` no longer flags a self-contained colour pair.** A chain that pins both the foreground and the background — `Image(systemName: "xmark.circle.fill").foregroundColor(.white).background(Color.black)` — renders identically in either appearance, so "may not adapt to Dark Mode" is the wrong complaint; whether the pair is legible is `color-contrast-insufficient`'s job and it checks exactly that case. Found by classifying every finding in this repo as good-example or bad-example: this pattern accounted for most of the rule's hits inside good examples, including three carousel overlays, the documentation close button, and a styled Create Account button. A colour pinned on its own is still reported.
- **`hardcoded-color` severity now depends on what the colour paints.** A fixed colour on **text** (`.foregroundColor`, `.foregroundStyle`) is reported as a `warning`, because it inverts against the background in the other appearance and is a near-certain Dark Mode defect. Decorative uses such as `.background()` and `.tint()` stay at `info`. Previously the whole rule was `info`, so it could never gate a build. Per-diagnostic severity was already supported via `severityOverride`; `severity_overrides` in `.a11ycheck.yml` still takes precedence.

#### Fixed

- **Two stale unit tests**, both failing on main before this change and unrelated to PR #27. `testRegistryHasAllRules` expected 43 rules against a registry of 44, and `testLabelInName_flagsSuffixOnly` still expected `warning` for the visible-text-not-at-start case that was deliberately upgraded to `error`. The suite now passes 125/125.
- **Rule count corrected from 43 to 44** across `README.md`, `a11y-check/README.md`, `Documentation/A11yCheck.md`, `A11yCheckView.swift`, and `AppStore.md`. `a11y-check --list-rules` reports 44.
- **WCAG criteria count corrected from 23 to 24** across the same files plus `SKILL.md`. Counted from the structured WCAG field of each rule only — criterion numbers that appear in rule description prose are ignored, and `2.4.6b` folds into `2.4.6` because the `b` suffix is a CVS internal test-case label rather than a WCAG criterion. `AppStore.md` now carries the exact command to recount, so the number can be re-derived instead of guessed.
- **Contributor-specific test fixture paths** replaced with neutral ones (`/tmp/checkout/MyApp`, `Modules/Feature/...`). They were absolute paths from the contributor's employer's build machine. String-only, so the test remains platform-independent.

## [iOS 26.7] - 2026-09-23

App Store release. The previously published version was **26.6**, so this release contains everything since then, including the work recorded below under the `26.7`, `26.8`, and `26.9` headers, which were never released to the App Store.

The app target's build number (`CURRENT_PROJECT_VERSION`) is `1`, and no bump is required: App Store Connect only requires a build number to be unique within a given version string, and 26.7 is a new version string.

The App Store description and other listing fields live in [AppStore.md](AppStore.md).

### App Store Release Notes

Copy the block below into the What's New field. Plain text, no Markdown — the App Store does not render it.

```text
New technique pages

• Accessibility Custom Content — attach extra details to an element so VoiceOver can offer them under the More Content rotor, without lengthening the element's name. Demonstrated with a seat map where a seat's window, middle, or aisle position exists only in the layout.
• Web View Dynamic Type — make text inside a WKWebView scale with Dynamic Type.
• Motion Actuation — offer an alternative to a shake gesture for people who cannot shake the device.

New examples on existing pages

• Drag & Drop — accessible .draggable() and .dropDestination(), plus what breaks without an accessibility action.
• Pickers — avoiding unexpected context changes when a control's value changes.
• Videos — why auto-playing audio is a barrier.
• Alerts — what goes wrong when focus is not returned to the trigger after dismissal.
• Accessibility Sort Priority — how misused sort priority reorders what VoiceOver reads.

Also in this release

• New Explore by Touch prototype reproducing a tab bar that VoiceOver cannot reach by touch, with an in-page breakdown of the three causes.
• Tabs now set a unique navigation bar title per tab.
• Fixed sample video URLs that had stopped loading.
• The Simulator's Hardware > Shake menu now triggers the Motion Actuation demo.
```

### a11y-check

These CLI changes were recorded under the app's release date. They ship to users as part of **[a11y-check 0.5.0]** above, which is cut from main and therefore includes them.

#### Changed

- **`label-in-name` rule** (`LabelInNameRules.swift`, WCAG 2.5.3): upgraded the "visible text present but not at the beginning" case from `warning` to `error`. WCAG 2.5.3 Understanding states the accessible name must be "identical to or begins with the same sequence of characters as the visible text label" — prepending non-visible text (e.g. `.accessibilityLabel("Quick reply: Yes")` on `Button("Yes")`) is a definitive failure because Voice Control prefix-matches against what users see on screen, not what comes after an invisible prefix. The diagnostic message now explicitly names the Voice Control impact and offers two fix options: move the visible text to the start of the label, or remove `.accessibilityLabel()` entirely so SwiftUI derives the accessible name from the visible label automatically.

#### Fixed

- **`--per-view` corrupting `--format html` output** (`A11yCheck.swift`, `HTMLFormatter.swift`). When running `a11y-check ... --format html --per-view`, the per-view scores were rendered using the terminal formatter (ANSI color codes, Unicode block-character progress bars) and printed unconditionally after the HTML body, making the HTML file unparseable in a browser. Per-view data is now computed once before the format switch. For `--format html` it is rendered as a native HTML table and embedded in the report. For `--format terminal` the colored terminal view is still printed as before. Other formats (`json`, `xcode`, `sarif`) silently skip the per-view section (no ANSI pollution).

#### Added

- **New rule `duplicate-button-label`** (`DuplicateButtonLabelRule.swift`, WCAG 2.4.6, error/serious). Flags two patterns: (1) `Button("same text")` appearing two or more times in the same file without a unique `.accessibilityLabel()` — VoiceOver users navigating by controls hear identical announcements and cannot distinguish which button acts on which item; (2) `Button("static label")` or any component with a `title: "static label"` argument used directly inside a `ForEach` closure — every iteration will produce the same label. Handles `String(localized: "...")` and ignores interpolated strings (dynamic by definition). Cross-file patterns (e.g., a `PSButton` inside a child component that is then used in a `ForEach`) are noted in the rule description as requiring manual audit. Registered in `RuleRegistry.swift` under Buttons. CVS test case TLASTIATI-1552 — 2.4.6b Descriptive Labels.

- **New rule `sort-priority-negative`** (`GroupingRules.swift`, WCAG 2.5.1 / 2.1.1 / 4.1.2, error/serious). Flags `.accessibilitySortPriority(-N)` with any negative numeric literal (`-1`, `-10`, `-1.5`, etc.). Sort priority also governs Explore by Touch hit testing — a negative-priority element loses hit tests to any overlapping default-priority (0) content, silently breaking VoiceOver Explore by Touch for floating overlays over scroll content. Empirically verified against the CVS Pharmacy app tab bar bug reproduced in `ExploreByTouchBrokenView`. The existing `sort-priority-overused` rule now skips negative literals so the two rules don't produce duplicate diagnostics on the same line. Includes 5 unit tests. Rule count updated from 42 to 43.
- **New rule `value-contains-role`** (`AccessibilityValueRules.swift`, WCAG 4.1.2). Flags `.accessibilityValue()` strings that contain role words like "button", "tab", "link", "toggle", "switch", "slider", "checkbox", "picker", "menu", or "search field". Values are for state (e.g. "50 percent", "selected item 2 of 5"), not role — VoiceOver announces the role automatically from accessibility traits. Placing a role word in the value causes VoiceOver to speak it twice and is often a symptom of a missing or removed trait. **Severity is `error` for most role words but downgraded to `warning` for `checkbox`** — iOS has no checkbox trait, so writing "checkbox" is a defensible workaround (WCAG 4.1.2 is already satisfied by the Toggle's Switch trait). Whole-word matching prevents false positives on descriptive terms like "linked" or "buttonhole". Applies to any view type, not just Button. Custom diagnostic messages for `checkbox` and `tab` point developers at the correct iOS pattern (Toggle + `.toggleStyle(CheckboxToggleStyle())` for checkboxes; `.isTabBar` / `.isSelected` traits for tabs). Includes 9 unit tests. Rule count updated from 41 to 42 across the app, docs, and READMEs.

### Documentation

#### Added

- **`AppStore.md`** — copy-paste source for the App Store Connect listing fields, holding the app name and a rewritten description. The previous live description had drifted, claiming 76 techniques when the index holds 89, so the file records which numbers are hand-maintained and where their source of truth is. The new description leads with the good-and-bad-example comparison rather than the format, since only the first few lines show before the "more" link; names WCAG 2.2 rather than bare WCAG; and advertises a11y-check, which the listing had never mentioned. Headings use Title Case rather than ALL CAPS, because some screen reader verbosity settings spell short all-caps strings out letter by letter. Release notes are deliberately not duplicated there — they stay in this file under each version's App Store Release Notes heading.

### iOSswiftUIa11yTechniques

#### Changed

- **Accessibility Sort Priority** documentation (`Documentation/AccessibilitySortPriority.md`): added a "Never use negative sort priority values" section explaining that sort priority also governs Explore by Touch hit testing, not just swipe reading order. Negative-priority overlays (e.g., a tab bar with `.accessibilitySortPriority(-1)`) lose hit tests to any overlapping scroll content, silently breaking Explore by Touch — a critical WCAG 2.5.1 / 2.1.1 failure. Includes concrete remediation steps and points readers at the `ExploreByTouchBrokenView` prototype. Added WCAG 2.1.1 Keyboard and 2.5.1 Pointer Gestures to the success criteria list.
- **Explore by Touch Broken** prototype (`ExploreByTouchBrokenView.swift`): restored `.accessibilitySortPriority(-1)` on the tab bar after empirical testing confirmed it is required — without it, Explore by Touch reaches the tabs. Doc comment updated to note the empirical confirmation.
- **Explore by Touch Broken** prototype (`ExploreByTouchBrokenView.swift`): wrapped the bug explanation panel in a `DisclosureGroup` so it is collapsed by default. Users tap the "Why the tab bar is unreachable by touch" header to expand.

#### Added

- **New technique page: Accessibility Custom Content** (`AccessibilityCustomContentView.swift`, `Documentation/AccessibilityCustomContent.md`). Covers `.accessibilityCustomContent` for attaching extra details to an element as labelled key and value pairs without adding them to its accessible name, exposed under VoiceOver's More Content rotor. Leads with Apple's own stated purpose from the WWDC21 session "Tailor the VoiceOver experience in your data-rich apps" — delivering information from data-rich elements concisely and only when someone wants it — rather than only the repo's rationale. Does not teach VoiceOver rotor gestures, just states where the details appear. Documented as an accessibility usability enhancement rather than a conformance requirement — not using it fails no success criterion, so the page lists its WCAG criteria as `N/A` and has no bad examples, matching the existing `Rotor.md` precedent. Good example is a seat map: each seat is a `Button` containing only `Text("14C")` with **no `.accessibilityLabel` anywhere**, so VoiceOver derives the name from the visible text, and `.accessibilityCustomContent` carries the two dimensions that exist nowhere as text — whether it is a window seat, middle seat, or aisle seat (conveyed only by the seat's column, `importance: .high` because it is the attribute people choose a seat by) and front/middle/rear cabin area (conveyed only by vertical position, default importance). Seats use `.frame(maxWidth: .infinity, minHeight: 44)` so a row of six plus the aisle always fits the screen width — a fixed 44pt width overflowed narrower devices, widening the scroll view and clipping the body text on both edges. Verified on an iPhone SE (3rd generation) simulator that the row fits and the 44pt touch target height is preserved. Both use a reusable `AccessibilityCustomContentKey` with a stable `id` so the details keep a consistent rotor position across the grid. Seats are `Toggle`s with a custom `SeatToggleStyle` so VoiceOver conveys both the on and the off state, which a `Button` with only `.isSelected` cannot. The prose stays on `.accessibilityCustomContent` rather than explaining selection semantics or toggle styling, which belong to the Toggles and Multi-Selection Lists pages. Documents the verified announcement: focusing an unselected window seat speaks "12A, Window seat, Switch button, off, Double tap to toggle setting", confirming that `.high` content is spoken after the accessible name and before the role, that an empty content key label yields just the value rather than a redundant "Position, Window seat", and that `.default` importance content is not announced at all until requested from the rotor. Documentation states the two rules that follow from "custom content adds, it never replaces": never put information there that sighted users do not already have, and never put essential information there. Includes a "Discoverability" section explaining that `.default` importance content is always reachable through the More Content rotor, but VoiceOver's Verbosity > More Content setting controls whether users get any cue that an element has it — speak a hint, play a sound, change pitch, or Do Nothing. Set to Do Nothing there is no cue at all, so this is a discoverability limit rather than an availability one, and `.high` importance is immune to it because VoiceOver speaks that content as part of the element's announcement. Verified against a real device configuration. Also notes `.default` vs `.high` behavior, the unavailable `String`-label overload (wrap in `Text` or use a key), and iOS 15 availability. Registered in `Techniques.swift`, `ContentView.swift`, and the README documentation index.
- **Explore by Touch Broken** prototype (`ExploreByTouchBrokenView.swift`): added an in-page bug explanation panel at the top of the scroll content. Describes the three compounding mechanisms — `.ignoresSafeArea(edges: .bottom)` on scroll content, `.accessibilitySortPriority(-1)` on the tab bar, and `.accessibilityElement(children: .combine)` on the cards — so readers can understand why the tab bar becomes unreachable via Explore by Touch even though swipe navigation still works. Panel uses a warning icon, orange border, and numbered steps with combined accessibility labels for VoiceOver. File-level doc comment expanded to describe the same three mechanisms.

#### Changed

- **Explore by Touch Broken** prototype (`ExploreByTouchBrokenView.swift`): combined `ContentCard` accessibility focus into a single element matching CVS `ActivityCardView` — `.accessibilityElement(children: .combine)` with a merged `accessibilityLabel` ("title. subtitle") and `.accessibilityAddTraits(.isButton)`. VoiceOver now announces the whole card as one button instead of stopping on title, illustration, and subtitle separately.
- **Explore by Touch Broken** prototype (`ExploreByTouchBrokenView.swift`): enlarged `ContentCard` to match the CVS Activity carousel cards — 360 pt tall, large 28 pt bold title at top, large centered SF Symbol illustration in the middle, `Divider` above a subtitle caption at the bottom, thin border + subtle shadow.
- **Explore by Touch Broken** prototype (`ExploreByTouchBrokenView.swift`): added `.accessibilitySortPriority(-1)` to the tab bar container, matching `UnifiedNavigationTabBarView`'s setting in the CVS codebase. SwiftUI builds the accessibility hit-test tree in priority order (higher first); scroll content (default priority 0) is therefore checked before the tab buttons (-1), so Explore by Touch on any part of the tab bar — not just the 32 pt empty zone — now focuses scroll content instead of a tab button, replicating the full CVS bug.
- **Explore by Touch Broken** prototype (`ExploreByTouchBrokenView.swift`): redesigned tab bar to match the CVS Pharmacy app visual — white pill with drop shadows (standard `backgroundBubble` mode), `systemFill` rounded-rect highlight on the selected tab (matches `TabsBubbleView.tabs`), CVS brand red icons, and 5 tabs (Home, Pharmacy, Health, Shop, Search) matching the real tab labels. Bug mechanisms unchanged: `.ignoresSafeArea(edges: .bottom)` on scroll content and `.padding(.top, 32)` empty zone above the pill.

## iOS 26.7 development — 2026-08-27

### iOSswiftUIa11yTechniques

#### Changed

- **Explore by Touch Broken** prototype (`ExploreByTouchBrokenView.swift`): rewrote to match `H100HomeScreenView` layout from the CVS codebase. Uses a `ZStack` (no overlay modifier) with the scroll content using `.ignoresSafeArea(edges: .bottom)` so it extends behind the floating tab bar. Tab bar sits inside the ZStack with `.padding(.top, 32)` matching `UnifiedNavigationTabBarView` — that 32 pt empty zone above the pill has no accessibility elements, so Explore by Touch there falls through to the scroll content. Tab buttons use `.accessibilityRemoveTraits(.isButton)` matching `BottomTabBubbleView`.

## iOS 26.7 development — 2026-08-26

### iOSswiftUIa11yTechniques

#### Added

- **Web View Dynamic Type** technique page (`WebViewDynamicTypeView.swift`) with good example (WKWebView using CSS `font: -apple-system-body` + `.id(dynamicTypeSize)` reload) and bad example (fixed `font-size: 16px` that ignores Dynamic Type). Demonstrates how to make web view text resizable with Dynamic Type (WCAG 1.4.4 Resize Text).
- **`WebViewDynamicType.md`** documentation explaining the CSS `-apple-system-*` font shorthands and the SwiftUI `.id(dynamicTypeSize)` reload pattern.

#### Changed

- Moved "Web View Apple System CSS Font Test" from Prototypes to the new **Web View Dynamic Type** technique page.
- Removed `WebView.swift` prototype file; replaced by `WebViewDynamicTypeView.swift` in the techniques layer.

## iOS 26.7 development — 2026-08-20

### Documentation

#### Changed

- Updated rule count from 37 to **41 rules** across **23 WCAG criteria** in `README.md`, `a11y-check/README.md`, `A11yCheckView.swift`, `A11yCheck.md`, and `SKILL.md`.
- Added missing rules (`video-audio-autoplay`, `motion-actuation-missing-alternative`, `input-triggers-context-change`, `draggable-missing-accessibility-action`) to the rules table in `a11y-check/README.md`.
- Fixed animation rule WCAG criterion in `a11y-check/README.md` table from `2.3.1` to `2.2.2`.
- Resolved unresolved git merge conflict in `SKILL.md`.

### a11y-check

#### Changed

- **`animation-missing-reduce-motion`** — downgraded from `error`/`serious` to `warning`/`moderate` and fixed WCAG criterion from `2.3.1` (Three Flashes, wrong) to `2.2.2` (Pause, Stop, Hide, Level AA). `@Environment(\.accessibilityReduceMotion)` is the SwiftUI mechanism for WCAG 2.2.2 — it stops auto-playing looping animations when the user enables Reduce Motion. Warning because static analysis cannot determine whether an animation loops >5 seconds, starts automatically, or is essential, and `withAnimation` is also used for incidental transitions that are hard to distinguish from problematic looping animations.

#### Added

- **`draggable-missing-accessibility-action`** (warning, WCAG 2.5.7, 2.1.1) — Flags `.draggable()`, `.dropDestination()`, or `.onDrag()` without `.accessibilityAction(named:)` alternatives. Covers both the SwiftUI Transferable API and the older UIKit-backed `.onDrag()` API. Covers the high-level SwiftUI drag-and-drop API; the existing `gesture-missing-alternative` rule covers the lower-level `.gesture(DragGesture())` API. Emitted as a warning because the accessibility actions may be defined in a parent view.
- **`motion-actuation-missing-alternative`** (warning, WCAG 2.5.4) — Flags `CMMotionManager` and CoreMotion update methods (`startAccelerometerUpdates`, `startGyroUpdates`, `startDeviceMotionUpdates`, `startMagnetometerUpdates`) without a confirmed UI control alternative in the same file. Emitted as a warning because the UI alternative may be in a parent view or different file.
- **`input-triggers-context-change`** (warning, WCAG 3.2.2) — Flags `.onChange` on `Picker`, `Toggle`, `Slider`, `DatePicker`, or `Stepper` whose closure calls `dismiss()` or mutates a navigation path. Emitted as a warning because the dismiss may be intentional with prior user notice.
- **`video-audio-autoplay`** (warning, serious, WCAG 1.4.2) — Flags `.play()` called inside `.onAppear {}` or `.task {}`, causing audio or video to start automatically without user initiation. Emitted as a warning because silent decorative video may be acceptable — review manually. Impact raised to `serious` (from `moderate`) to reflect WCAG Level A requirement.

### iOSswiftUIa11yTechniques

#### Added

- **Motion Actuation** technique view (`MotionActuationView.swift`) with good example (CMMotionManager + Undo Button) and bad example (CMMotionManager only, no Button alternative). Demonstrates the `motion-actuation-missing-alternative` rule (WCAG 2.5.4).
- **Drag & Drop** — added good and bad `.draggable()` / `.dropDestination()` API examples to `DragDropView.swift`. Good example includes `.accessibilityAction(named: "Move Up/Down")`; bad example uses `.draggable()` without any accessibility actions. Demonstrates the `draggable-missing-accessibility-action` rule (WCAG 2.5.7).
- **Pickers** — added Context Changes on Input good and bad examples to `PickersView.swift`. Good example uses a separate Save Button for dismiss; bad example calls `dismiss()` directly inside `.onChange`. Demonstrates the `input-triggers-context-change` rule (WCAG 3.2.2).
- **Videos** — added Auto-play bad example to `VideosView.swift` showing `.onAppear { player.play() }`. Demonstrates the `video-audio-autoplay` rule (WCAG 1.4.2).

#### Fixed

- **Videos** — replaced bad example video URLs (`commondatastorage.googleapis.com`) which now return 403 with working alternatives: `learningcontainer.com` (bad player example) and `filesamples.com` (auto-play example).
- **Motion Actuation** — Simulator `Hardware > Shake` now triggers the undo demo. The Simulator sends `UIEvent.motionShake` through the UIKit responder chain, not through `CMMotionManager`; added `ShakeDetector: UIViewControllerRepresentable` (wrapping a `UIViewController` that overrides `motionEnded`) as a companion to the existing `CMMotionManager` path, which continues to handle real-device shake.
- `XcodeFormatter` now maps `.info` severity diagnostics to `note:` (Xcode inline annotation level) instead of `warning:`. Previously info-level findings appeared as warnings in the Xcode issue navigator.

## iOS 26.7 development — 2026-08-13

### iOSswiftUIa11yTechniquesUITests

#### Fixed

- `testA11yCheck` and `testInformative` now report all `performAccessibilityAudit` failures in a single run. Previously each test would throw and stop at the first issue; now all issues are collected via the `issueHandler` closure and reported individually with `XCTFail`.
- New `XCTestAccessibilityView` page added with intentional good/bad examples for each `performAccessibilityAudit` failure type: missing accessibility label (button wrapping a shape with no label), insufficient contrast (light gray text on explicit white background), small hit area (20×20 button), and visually clipped text. Paired `testXCTestAccessibility()` uses the collect-all-failures pattern and scrolls down before the second audit to reveal the bad examples section, ensuring all failures are detected.

## iOS 26.7 development — 2026-07-29

### iOSswiftUIa11yTechniques

#### Fixed

- `TabsGoodView` now shows a unique navigation bar title per tab ("Home" or "Messages") that updates as the user switches tabs, satisfying WCAG 2.4.2. A `@State private var selectedTab` drives `TabView(selection:)` and the `.navigationTitle` is derived dynamically from the selected tab index.
- `MessagesTabView` `.navigationTitle("Messages")` removed — navigation title is now managed centrally by `TabsGoodView` based on the selected tab, so individual tab content views no longer need to set their own title.

### a11y-check

#### Added

- `--base-path <path>` flag strips the given directory prefix from all file paths in every output format (JSON, SARIF, HTML, plain text). Use `--base-path ${{ github.workspace }}` in GitHub Actions to show relative paths instead of full runner paths (e.g. `PackageSources/MyView.swift` instead of `/Users/ec2-user/actions-runner/…/PackageSources/MyView.swift`)
- GitHub Actions PR artifact now includes both `a11y-report.html` (human-readable) and `a11y-results.json` alongside each other — no more reading raw JSON to understand violations
- GitHub Actions PR comment now includes a collapsible section listing every violation with file path, line number, rule ID, WCAG criterion, impact level, and fix suggestion — no need to download the artifact to see all errors
- `--create-github-issues` flag: creates a GitHub issue for every accessibility finding using the `gh` CLI. Issues are assigned to **Copilot** by default (`--github-assign-copilot`, on by default) so GitHub Copilot can automatically open a fix PR for each one. Each issue includes the rule ID, severity, WCAG criteria, file path, line number, source snippet, suggested fix, and a "For Copilot" prompt section.
- `--github-repo <owner/repo>`: specify the target repository. Auto-detected from the git remote when omitted.
- `--github-assign-copilot` / `--no-github-assign-copilot`: assign issues to the `copilot` GitHub user for automated fix PRs (default: on).
- `--github-labels <labels>`: comma-separated labels to apply to created issues (default: `accessibility,a11y`).
- `--github-group-by <diagnostic|file|rule>`: control how findings are grouped into issues. `diagnostic` (default) creates one issue per finding; `file` groups all findings in a source file into a single issue; `rule` groups all occurrences of the same rule across files into a single issue.
- `--dry-run` now also previews GitHub issue creation when used with `--create-github-issues` — prints the issue titles that would be created without calling the GitHub API.
- When `--fix` and `--create-github-issues` are combined, auto-fixes are applied first and issues are only created for findings that couldn't be auto-fixed.

#### Fixed

- `missing-navigation-title` now also flags screen-level `View` structs (those whose `body` root is a `ScrollView` or `List`) that have no `.navigationTitle()` anywhere in their body. These are navigation-destination views that are pushed onto a parent `NavigationStack` defined in another file — the previous rule only caught `NavigationStack` containers directly, missing destination views like `PageTitleBad` that live in their own file.
- `image-missing-label` no longer flags images inside reusable components (cards, list rows, Pulse components, etc.) where an ancestor view correctly manages the component's accessibility as a single element via `.accessibilityElement(children: .ignore)`, `.accessibilityElement(children: .combine)`, or `.accessibilityHidden(true)`. Previously the rule produced false positives in these cases because static analysis can't trace accessibility contracts across files. Images in components that don't use any of these patterns are still flagged — so components that genuinely lack accessibility remain visible to the tool.
- `image-missing-label` no longer flags images inside components where the enclosing struct has a stored property of type `Image` (the image is injected from outside and the caller controls its label) or a stored property named `accessibilityLabel` (the component is explicitly designed to receive a label from its caller). Both conditions are detected by inspecting the enclosing struct's stored properties at the call site.
- `missing-navigation-title` auto-fix (`--fix`) now correctly inserts `.navigationTitle("Page Title")` on the first child view inside the `NavigationStack` closure instead of on the `NavigationStack` itself (which produced a no-op modifier). The HTML report "FIXED CODE" preview for this rule is also suppressed — rather than showing a syntactically invalid placement — until the user applies the actual fix. Suggestion text updated to "on the root view inside the NavigationStack" to clarify the correct placement.
- `tap-gesture-missing-button-trait` rule no longer flags `.onTapGesture` closures whose only statement is a keyboard-dismiss call (`hideKeyboard()`, `dismissKeyboard()`, `endEditing(...)`, `resignFirstResponder()`) — these are background dismiss gestures, not interactive UI controls, and do not need `.accessibilityAddTraits(.isButton)`
- HTML report "FIXED CODE" block for `fixed-font-size` now shows `.font(.body)` instead of the full suggestion description (`.font(.system(size:)) with .font(.body))`) — the parser now correctly extracts the replacement from "Replace X **with** Y" suggestions rather than taking everything from the first `.` to the last `)`
- HTML report "FIXED CODE" block for `toggle-missing-label` now shows both fix options: the preferred `Toggle("Label", isOn: $binding)` (visible label) and the alternative `.accessibilityLabel("Label")` (for when a separate `Text` label element is used); the dual-option pattern is handled generically for any suggestion formatted as `"Add Call(args) — description; or .modifier(...)"`
- HTML report FIXED CODE blocks no longer show modifiers placed inside a view's body. Previously, when the highlighted `>` line opened a multi-line trailing closure (e.g., `HStack {`, `VStack {`, `ScrollView {`, `Button {`), the fix modifier was displayed indented under the opening line, making it appear to be inside the view — but modifiers must go after the closing `}`. The `generateCorrectedSnippet` function now suppresses FIXED CODE when the highlighted line ends with `{` (but not an inline `{}`), since the correct "after `}`" position can't be shown in a static text snippet. The suggestion text already explains exactly what to add and where.
- `missing-navigation-title` `--fix` auto-fix for screen-level destination views (Pattern 2: `View` structs with `ScrollView`/`List` as body root) now correctly inserts `.navigationTitle()` on the first content view inside the `ScrollView`/`List` closure (e.g., on `VStack.padding()`), matching the correct SwiftUI placement. Previously it incorrectly attached the modifier to the `ScrollView` container itself. Suggestion text updated to clarify the correct placement.
- HTML report FIXED CODE blocks for container views (HStack, VStack, ZStack, ScrollView, Button with closure, etc.) now show an abbreviated form — the container opening line, `// …`, an implied closing `}`, and the fix modifier after it — so the correct "after `}`" placement is visually clear. Previously these showed the modifier appearing inside the view body.
- HTML report FIXED CODE now correctly strips role/heading words from accessibility label string literals when the suggestion says `Remove "WORD" from …`. For example, `image-label-contains-role` on `.accessibilityLabel("Heart icon")` now shows `.accessibilityLabel("Heart")`. `fake-heading-in-label` on `.accessibilityLabel("heading Profile Options")` now shows `.accessibilityLabel("Profile Options")` with `.accessibilityAddTraits(.isHeader)` added.
- HTML report FIXED CODE for container views (HStack, VStack, ZStack, ScrollView, Button with closure, etc.) now shows the actual child lines from the source snippet between the opening `{` and the implied closing `}`, making it clear what is inside the container and that the modifier goes after `}`. Previously the children were hidden behind a `// …` placeholder.
- HTML report FIXED CODE now applies word removal (`Remove "WORD" from …` suggestions) to non-highlighted context lines in the snippet, not only to the flagged line itself. This fixes `button-label-contains-role` where the `.accessibilityLabel("Edit button")` modifier is on a separate line from the flagged `Button {} label: {` view — the fixed label is now highlighted green in the FIXED CODE.
- HTML report FIXED CODE now supports view-name substitution for `Replace ViewA with ViewB` suggestions. `button-used-as-link` now shows `Link("Click here") {` replacing `Button("Click here") {` so the required change is visually clear.
- HTML report FIXED CODE snippet window is now expanded to 5 context lines after the flagged line when the flagged line opens a trailing closure (ends with `{`). This ensures container children (e.g., Image and Text inside an HStack) are visible in both the CURRENT CODE and FIXED CODE blocks. Non-container flagged lines now show 3 context lines after (up from 1) so gesture modifiers and nearby modifiers are visible.
- HTML report FIXED CODE for `line-limit-1` now shows `.lineLimit(3)` replacing `.lineLimit(1)`. Previously "Remove .lineLimit(1) or increase to .lineLimit(3) or higher" was parsed with `lastIndex(of: ")")` spanning the entire suggestion, producing garbled output. The "or increase to" pattern is now detected and the replacement modifier is extracted from the second half.
- `missing-navigation-title` Pattern 2 now performs a cross-file pre-pass before per-file analysis to detect View struct names that receive `.navigationTitle()` from a parent navigation container at the call site (rather than setting it in their own body). The pre-pass scans files containing `@ViewBuilder` functions and finds patterns like `getItemDetailView(for: technique).navigationTitle(technique.name)` — all View types constructed inside the `@ViewBuilder` helper are added to an "externally titled" exemption set, and Pattern 2 skips them. This eliminates the false positives for all 11 watchOS technique views (`InformativeImagesWatch`, `TabsWatch`, `SheetsWatch`, etc.) which correctly receive their title from `ContentViewWatch` via a `@ViewBuilder` dispatch function.
- HTML report FIXED CODE modifier extraction now uses balanced-parenthesis matching instead of `lastIndex(of: ")")`. This fixes suggestions whose description text contains extra `)` characters after the modifier (e.g. "Add .navigationTitle("Page Title") on the content view inside the body's ScrollView or List (e.g., on VStack)"). Previously `lastIndex` would pick up the `)` in "(e.g., on VStack)" and include the entire description as the modifier text.
- HTML report FIXED CODE for `missing-navigation-title` (Pattern 2: screen-level `View` with `ScrollView`/`List` root) now places `.navigationTitle("Page Title")` at the child-view indent level inside the container, before the container's closing `}`. Previously the modifier was placed after the `ScrollView`/`List` closing `}`, which is the wrong SwiftUI placement — the title must chain on the content view (e.g., `VStack`) inside the container.
- HTML report FIXED CODE for `hardcoded-color` (and any "Remove .modifier() description" suggestion) now deletes the flagged modifier line from the FIXED CODE block, so the code shown is what it looks like after removal. Previously the line appeared unchanged.
- `missing-navigation-title` diagnostic message now says "which **page** they're on" instead of "which **screen** they're on" to match SwiftUI/WCAG terminology
- SARIF output now includes the required `artifactChanges` property in each `fixes` entry, resolving validation errors when uploading to GitHub Code Scanning
- Documented that `upload-sarif` works automatically on public repositories; private repositories require GitHub Advanced Security (GHAS) to be enabled

## [26.9 — not an App Store release] - 2026-07-13

### a11y-check

#### Fixed

- `color-contrast-insufficient` rule now checks dark-mode and Increase Contrast asset variants — `.xcassets` color sets with `dark` or `high-contrast` appearance entries are resolved per theme and contrast is evaluated for each; the diagnostic message names the failing theme (e.g. "…in Dark Mode…"). Light-mode-only catalogs are unaffected.
- `color-contrast-insufficient` rule now pairs a text view's foreground color with the nearest enclosing container's (VStack, HStack, ZStack, ScrollView, List, etc.) `.background` when no same-chain background is present. Sibling view backgrounds are never paired. Ancestor-sourced diagnostics include a note "(background inherited from enclosing container)".
- `color-contrast-insufficient` rule now applies the WCAG 1.4.3 large-text threshold (3.0:1) to `.font(.system(size: N))` when `N ≥ 18`, or `N ≥ 14` with a bold/semibold/heavy/black weight. Previously only named styles (`.largeTitle`, `.title`, `.title2`, `.title3`) triggered the lower threshold.
- Fixed an internal `isInsideClosure` guard that was checking parent nodes in the wrong direction, causing all text views inside container closures to be silently skipped by the contrast rule regardless of whether a valid foreground/background pair existed. Replaced with `ModifierCollector.collectChainOnly` which is correct-by-construction.

#### Changed

- `AssetCatalogParser.discoverColors(in:)` now returns `ThemedColorMap` (`[String: ThemedColor]`) instead of a flat `[String: RGBA]`. `ThemedColor` carries `light`, `dark`, `highContrast`, and `darkHighContrast` variants with a `resolve(darkMode:contrastMode:)` helper. This is a **minor-version API change** — callers that assign to `RuleRegistry.assetColors` must update to `ThemedColorMap`. (WCAG 1.4.3)
- Added `bold`, `fontWeight`, and `italic` to `ModifierCollector.trackedModifiers`.

## [26.8 — not an App Store release] - 2026-06-10

### iOS App

#### Added

- Bad example native alert without focus management on Alerts technique page — uses `.alert()` but does not use `AccessibilityFocusState` to return focus to the trigger button when dismissed

### a11y-check

#### Added

- `button-group-missing-container-label` rule (warning, WCAG 1.3.1) — flags HStack/VStack/LazyVGrid/LazyHStack containers of 2+ Buttons that have a visible group label (preceding Text) but are missing `.accessibilityElement(children: .contain)` and/or `.accessibilityLabel()`, so VoiceOver users hear the group context when navigating to the buttons

## [26.7 — not an App Store release] - 2026-05-19

### Documentation

#### Added

- Orientation (WCAG 1.3.4) section in SKILL.md covering the `orientation-lock` rule with good/bad code examples
- Toggle, Slider, and Stepper code examples in Form Controls section of SKILL.md
- Code examples for Reading Order / Grouping (combine and ZStack patterns) in SKILL.md
- Tab Bars code examples (good/bad tab labels, badge accessibility) in SKILL.md
- Contrast code example showing insufficient `Color(red:green:blue:)` contrast in SKILL.md
- Long press and context menu hint examples in Accessibility Hint section of SKILL.md

#### Changed

- Clarified that accessibility hints are required for complex gesture elements (long press, context menu, swipe actions, drag) in SKILL.md
- Expanded ZStack guidance explaining source-order vs visual-order confusion and overuse of `.accessibilitySortPriority()` in SKILL.md
- Clarified that tabs without any label are invisible to VoiceOver in SKILL.md

### iOS App

#### Added

- Bad sort priority example on Accessibility Sort Priority technique page — NavigationLink opens a page with incorrect `.accessibilitySortPriority` values that make VoiceOver read a bottom tab bar first

### a11y-check

#### Added

- `sort-priority-overused` rule (warning, WCAG 1.3.2) — flags `.accessibilitySortPriority()` usage for review since it overrides VoiceOver's default reading order and is frequently misused

#### Fixed

- `image-missing-label` and `missing-accessibility-grouping` rules no longer flag views inside `label:` closures (e.g., `Menu { } label: { ... }`) — SwiftUI already groups label closure content as a single accessibility element

## [26.6] - 2026-05-01

### iOS App

#### Added

- Accessibility Label technique page with good and bad examples
- Accessibility Value technique page with good and bad examples for custom controls
- Accessibility Hint technique page with good and bad examples following Apple's hint guidelines
- Custom choice buttons good and bad examples added to Radio Buttons technique

### Documentation

- Accessibility Label documentation page with WCAG 1.1.1 and 4.1.2 references
- Accessibility Value documentation page with WCAG 4.1.2 reference
- Accessibility Hint documentation page with WCAG 3.3.2 reference
- Added Apple Developer Documentation links to all 83 technique documentation pages
- Added A-Z section headings to README technique index
- Added SKILL.md AI coding skill for SwiftUI accessibility with all 35 a11y-check rules as coding guidelines

### a11y-check

#### Added

- `picker-style-missing-accessibility` rule (error, WCAG 4.1.2) — flags Pickers using `WheelPickerStyle` or `SegmentedPickerStyle` missing `.accessibilityLabel()` or `.accessibilityElement(children: .contain)`, with auto-fix support
- Segmented picker good and bad examples added to a11y-check technique page
- `pickerStyle` added to tracked modifiers in ModifierCollector

## [26.5] - 2026-05-01

### iOS App

#### Added

- a11y-check technique page with good and bad examples for all 31 static analysis rules
- Contrast technique page with good and bad examples for text contrast (WCAG 1.4.3) and non-text contrast (WCAG 1.4.11)
- Alphabetical section headings on technique index for VoiceOver rotor navigation (issue #14)
- Badge accessibility examples for custom tab bars (good and bad) in Tabs technique
- Drag & Drop technique with accessible reorder controls (tap-to-select, Move Up/Down buttons, accessibility actions)
- Multi-Selection Lists technique with good and bad examples using `.accessibilityAddTraits(.isSelected)` and `.accessibilityValue`

#### Changed

- Converted all PreviewProvider structs to #Preview macro
- `image-label-contains-role` rule no longer flags "photo" and "picture" (valid descriptive terms)
- `gesture-missing-alternative` rule now requires visible single-tap Button alternative for touch users
- `tabview-missing-label` moved from Animation to its own Tab Bars category

### Documentation

- Contrast documentation page with WCAG 1.4.3 and 1.4.11 references
- XCTest Accessibility Testing documentation page with `performAccessibilityAudit()` and manual assertions guide
- a11y-check documentation page with all 17 WCAG success criteria references
- Drag & Drop documentation page with WCAG 2.1.1 and 2.5.7 references
- Multi-Selection Lists documentation page with WCAG 1.3.1 and 4.1.2 references

## [26.3] - 2026-04-29

### iOS App

#### Added

- Language of Page technique with good and bad examples using `.environment` locale
- Switch Control action icon bad example
- Accessibility action label icons
- `dynamicTypeSize` range capping technique with good and bad examples
- Bad example for uncapped `largeTitle` heading with card layout
- `fullScreenCover` examples added to Sheets technique

#### Changed

- Language of Page uses `.environment` locale instead of per-element `languageIdentifier`
- Dynamic Type capped heading examples consolidated with improved details

#### Fixed

- Build error from non-existent `accessibilityLanguage` replaced with `languageIdentifier`
- Xcode project cleaned up: removed deleted file references, suppressed SwiftLint warning
- Popover typo in Sheets documentation

### a11y-check

#### Added

- `a11y-check` CLI tool for static accessibility analysis of SwiftUI source code
- WCAG 2.2 accessibility scoring
- Form control, button, and link rules
- Touch target size rule with padding and spacing awareness
- Impact dimension (critical, serious, moderate, minor) for rules
- HTML accessibility report generation
- SARIF output format
- Auto-fix capability
- Trend tracking and per-view scoring
- Xcode build plugin
- Baseline support
- Watch mode and report diff
- Badge generator for accessibility score
- Homebrew formula
- GitHub Actions workflow
- `--lines` flag for output

#### Changed

- Rule severities updated: WCAG failures elevated to error, `heading-trait-missing` changed to needs review
- Info-level diagnostics shown as Needs Review in HTML report
- Simplified score output: removed POUR breakdown, shows failed WCAG criteria

#### Fixed

- Touch target false positives removed; 44pt recommendation removed
- `address2` field incorrectly inferring `streetAddressLine1` instead of `Line2`
- WCAG links corrected to use Understanding pages
- `textContentType` inference from field context
- Link underlines and color contrast in HTML report

### a11y-check

#### Added

- Label in Name rule (WCAG 2.5.3)

### Documentation

- 5 missing technique documentation pages added
- Main README rewritten with improved intro, `a11y-check` stats, MCP wording
- Updated READMEs for 31 rules and 17 WCAG criteria
- MCP server setup for Windsurf, Claude Desktop, and VS Code/Copilot
- Copyright years updated to 2026

### CI/Infrastructure

- Accessibility snapshots workflow updated to macOS 15

## [26.2] - 2026-02-12

### iOS App

#### Added

- Dynamic `AccessibilityFocusState` examples
- Choice button group error validation technique

#### Changed

- Accessibility traits documentation updated
- Copyright years updated to 2026

### CI/Infrastructure

- Accessibility snapshot testing configuration added

## [26.1] - 2026-01-07

### iOS App

#### Added

- Headings and labels technique
- Dim flashing lights technique with documentation

#### Fixed

- Fixed height bad example corrected

### CI/Infrastructure

- SwiftLint build phase integration
- SwiftLint GitHub Actions workflow with accessibility-specific custom rules
- Pull request template with accessibility checklist
- Custom `.swiftlint.yml` rules for accessibility checks

## [26.0] - 2025-09-04

### iOS App

#### Added

- Containers technique
- Toolbars technique and documentation
- TipKit integration

#### Changed

- Adjustable action example fixed for Voice Control
- Pickers view updated
- ScrollView added for Dynamic Type support

#### Fixed

- Bad sheet missing ScrollView
- Video hint correction

### Documentation

- Radio buttons documentation updates
- Documentation links across multiple technique pages

---

For changes prior to version 26.0, see the [git log](https://github.com/cvs-health/ios-swiftui-accessibility-techniques/commits/main).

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






