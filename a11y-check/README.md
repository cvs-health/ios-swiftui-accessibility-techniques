# A11y Checker (a11y-check)

![a11y score](a11y-badge.svg)

Static analysis for Swift/SwiftUI accessibility issues, mapped to [WCAG 2.2](https://www.w3.org/TR/WCAG22/) success criteria. Runs on your source files and reports missing labels, incorrect traits, touch target sizes, color contrast, dynamic type, and more — with 48 rules across 24 WCAG criteria. Includes a **WCAG 2.2 scoring system** that grades your files or entire project from 0–100.

## Check your own iOS app

1. **Install** a11y-check once (see [Installation](#installation) below).
2. **Run it:** Open Terminal, go to your app's project folder, and run:

   ```bash
   cd /path/to/YourApp
   a11y-check .
   ```

   The `.` means "this folder" — a11y-check scans all `.swift` files recursively and prints issues with file and line.

**Quick tips:**

```bash
a11y-check . --only error          # Show only errors
a11y-check . --format xcode        # Output for Xcode build phases
a11y-check . --diff                # Only issues on lines you changed
a11y-check MyView.swift --lines 50-120  # Check only specific lines
a11y-check . --fix                 # Auto-fix issues where possible
a11y-check . --fix --dry-run       # Preview fixes without applying
a11y-check . --create-github-issues            # Create a GitHub issue per finding (requires gh CLI)
a11y-check . --create-github-issues --github-group-by file  # One issue per file
a11y-check . --create-github-issues --dry-run  # Preview without creating
a11y-check . --per-view            # Score each SwiftUI View separately
a11y-check . --no-trend            # Disable automatic trend tracking
a11y-check --baseline-save         # Save current issues as baseline
a11y-check . --baseline            # Only report new issues (not in baseline)
a11y-check . --format sarif > results.sarif  # SARIF for GitHub code scanning
a11y-check . --base-path /path/to/workspace  # Strip prefix from all file paths (use in CI)
a11y-check . --badge > badge.svg   # Score badge for README
a11y-check . --watch               # Re-run on file changes
a11y-check --generate-docs > RULES.md  # Generate rule docs
a11y-check --list-rules            # List all 48 rules
```

Every run automatically includes a **WCAG 2.2 accessibility score** (0–100 with letter grade) after the diagnostics. Use `--min-score 80` to fail CI if the score drops below a threshold.

## Installation

Requires Swift 5.9+ and macOS 13+.

### Homebrew (easiest)

```bash
brew tap cvs-health/ios-swiftui-accessibility-techniques https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git
brew install cvs-health/ios-swiftui-accessibility-techniques/a11y-check
```

This installs the latest tagged release. To build unreleased changes from `main` instead, add `--HEAD`.

If the build fails with `cannot find type 'SendableMetatype' in scope`, run:  
`env -u SDKROOT brew install cvs-health/ios-swiftui-accessibility-techniques/a11y-check`

Then run `a11y-check` from anywhere. Run `a11y-check --version` to verify the install. Run `which a11y-check` to confirm the install path (typically `/opt/homebrew/bin/a11y-check`).

> **Note:** If you later build a newer version from source, the Homebrew-installed binary remains at the old version until you reinstall. See [Keeping the binary up to date](#keeping-the-binary-up-to-date) under Xcode integration.

### Build from source

```bash
git clone https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git
cd ios-swiftui-accessibility-techniques/a11y-check
./generate-build-info.sh   # stamps the git commit into --version
swift build
```

`generate-build-info.sh` is optional for a working binary but **required before tagging a
release**, and worth running for any build you will audit with. `BuildInfo.swift` is a
tracked file rather than a build product — SwiftPM prebuild plugins run sandboxed and
cannot shell out to `git`, so nothing stamps it automatically. Unstamped, `--version`
reports `unreleased`; from a modified tree it reports `<commit>-dirty`. Both are accurate,
which is the point: `Examples/XcodeAuditProject` prints `--version` beside its results so
you can tell whether an audit ran on a current build, and a hash that silently names the
wrong commit defeats that.

The binary is at `.build/debug/a11y-check` (or `.build/release/a11y-check` after `swift build -c release`).

### Swift Package Manager plugin

Add a11y-check as a package dependency and run it without installing anything:

**In Xcode:** File > Add Package Dependencies > paste:
```
https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git
```

**Or in your Package.swift:**
```swift
dependencies: [
    .package(url: "https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git", branch: "main"),
]
```

Then run:

```bash
swift package --allow-writing-to-package-directory a11y-check
```

The plugin scans all Swift source targets in your package automatically.

## Usage

```bash
# Check current directory (all .swift files)
a11y-check .

# Check a specific file or directory
a11y-check Sources/MyApp/
a11y-check Sources/Views/ProfileView.swift

# List all rules
a11y-check --list-rules

# Only show errors (skip warnings/info)
a11y-check . --only error

# Disable specific rules
a11y-check . --disable image-missing-label,fixed-font-size

# Use a config file
a11y-check . --config .a11ycheck.yml
```

### Output formats

```bash
# Default: colored terminal output
a11y-check .

# JSON (for CI pipelines and tooling)
a11y-check . --format json

# Xcode (for build phase scripts — shows inline in the editor)
a11y-check . --format xcode

# HTML report (WCAG summary, code snippets, fix suggestions)
a11y-check . --format html > report.html

# SARIF (for GitHub code scanning)
a11y-check . --format sarif > results.sarif
```

### Diff-only mode

Only report issues on lines you changed — perfect for enforcing "no new accessibility issues" without drowning in legacy violations:

```bash
# Issues on uncommitted changes only
a11y-check . --diff

# Issues on changes vs. a branch
a11y-check . --diff --diff-base main
```

## Exit codes

| Code | Meaning |
|------|---------|
| `0` | Ran successfully and found nothing |
| `1` | Ran successfully and **found at least one finding** |
| `2` | Could not run — bad arguments, unreadable path, unparseable config |

`1` is a result, not an error. Anything consuming a11y-check must parse the output rather than
branch on the status: a CI integration that treats `1` as failure fails every pull request that
has a single `info` finding. In a shell wrapper this means `set -e` will exit on the first
finding unless the call is guarded:

```bash
json=$(a11y-check Sources --format json --no-trend) || true
```

## Configuration is validated, and silently-ignored keys are reported

A key the parser does not recognise is ignored, which means a typo in `.a11ycheck.yml` would
otherwise be indistinguishable from a working config — and the usual direction of that mistake
makes a CI gate *stricter* than intended, with nothing to say so. Unrecognised keys, and keys at
the wrong nesting level, are reported on **stderr** so machine-readable output on stdout stays
clean:

```
warning: .a11ycheck.yml: Unknown top-level key `excluded_paths` was ignored. Did you mean `exclude_paths`?
warning: .a11ycheck.yml: `heading_font_deny` is a rule option and was ignored at the top level. Move it under `options:`.
warning: .a11ycheck.yml: Unknown option `options.heading_fontz` was ignored. Did you mean `heading_fonts`?
```

The nesting case is called out separately from an unknown key because the fix differs. All four
of these were real mistakes made while writing a config by hand during adoption, and all four
passed silently before.

## Accessibility scoring

Every `a11y-check` run automatically calculates a **WCAG 2.2 accessibility score** (0–100) with a letter grade and appends it after the diagnostics. No extra commands needed — the score appears in all output formats (terminal, JSON, Xcode, and HTML).

```
5 errors, 3 warnings in 4 files

WCAG Score: 62.5 / 100  (D)
  [████████████░░░░░░░░]   62.5%  8 criteria passed, 2 failed — 5 errors, 3 warnings

Failed WCAG criteria:
  ✗ 1.1.1 Non-text Content  (3 errors)
  ✗ 1.3.1 Info and Relationships  (2 errors, 1 warning)

Needs review:
  ⚠ 2.4.6 Headings and Labels  (1 warning)
```

Use `--min-score` to enforce a minimum score threshold:

```bash
# Fail if score drops below 80
a11y-check . --min-score 80
```

### What the score includes

- **Overall score** (0–100) with a letter grade (A+ through F)
- **Failed WCAG criteria** — lists each failed success criterion with error/warning counts
- **Needs review** — criteria with warnings but no errors
- **HTML reports** additionally include a full 48-criteria WCAG 2.2 conformance table with per-criterion status and links to the spec
- **JSON output** includes a `score` object alongside `diagnostics` with grade, failed criteria, and review criteria

### Impact levels

Every rule has an **impact** level that describes how much a violation affects users with disabilities, independent of WCAG conformance status:

| Impact | Meaning | Example rules |
|--------|---------|---------------|
| **Critical** | Content completely inaccessible | `image-missing-label`, `textfield-missing-label`, `hidden-parent-with-controls` |
| **Serious** | Major barrier, workaround may exist | `color-contrast-insufficient`, `small-touch-target`, `heading-trait-missing` |
| **Moderate** | Inconvenient but usable | `input-missing-purpose`, `button-label-contains-role` |
| **Minor** | Annoyance, best-practice | `image-label-contains-role`, `hardcoded-color` |

Impact appears as a badge in HTML reports, as a label in terminal/Xcode output, and as a field in JSON and SARIF output.

### How scoring works

The overall score combines two components equally:

1. **Criteria coverage (50%)** — what percentage of checked WCAG criteria pass. Errors cause a criterion to fail; warnings put it in "review" status (counted as a conditional pass with a small penalty).
2. **Issue density (50%)** — a deduction based on issue counts normalized across files, **weighted by impact**. Base penalties are: errors −5, warnings −2, info −0.5. These are then multiplied by an impact weight:
   - Critical: **2.0x** (a critical error deducts 10 points)
   - Serious: **1.5x** (a serious error deducts 7.5 points)
   - Moderate: **1.0x** (unchanged)
   - Minor: **0.5x** (a minor warning deducts only 1 point)

Per-file scores start at 100 and deduct per issue using the same severity weights. The letter grade maps the overall score to a traditional A+–F scale.

### Scoring in CI

Use `--min-score` as a quality gate to prevent accessibility regressions:

```yaml
- name: Accessibility check
  run: a11y-check Sources/ --min-score 80
```

Or capture the full output (diagnostics + score) as JSON:

```yaml
- name: Accessibility check
  run: a11y-check Sources/ --format json > a11y-results.json
- name: Upload results
  uses: actions/upload-artifact@v4
  with:
    name: a11y-results
    path: a11y-results.json
```

## Auto-fix

Use `--fix` to automatically apply available fixes to your source files:

```bash
a11y-check . --fix
```

Preview what would change without modifying files:

```bash
a11y-check . --fix --dry-run
```

### Rules with auto-fix

| Rule | Fix applied |
|---|---|
| `heading-trait-missing` | Appends `.accessibilityAddTraits(.isHeader)` to the view's modifier chain |
| `fake-heading-in-label` | Removes the word "heading" from the `.accessibilityLabel()` string |
| `image-label-contains-role` | Removes role words ("image", "icon", "graphic") from the label string |
| `missing-accessibility-grouping` | Appends `.accessibilityElement(children: .combine)` to the HStack/VStack |
| `button-group-missing-container-label` | Appends `.accessibilityElement(children: .contain)` to the button group container |
| `fixed-font-size` | Replaces `.font(.system(size: N))` with `.font(.body)` |
| `line-limit-1` | Removes `.lineLimit(1)` entirely |
| `hardcoded-color` | Removes the hardcoded color modifier (`.foregroundColor(.black)`, etc.) to restore SwiftUI's adaptive defaults |
| `input-missing-purpose` | Appends `.textContentType(...)` with the inferred content type |
| `button-label-contains-role` | Removes the word "button" from the `.accessibilityLabel()` string |
| `value-contains-role` | Removes the offending role word ("button", "tab", "link", …) from the `.accessibilityValue()` string |
| `small-touch-target` | Increases `.frame(width:height:)` to the 24×24pt minimum |

Use `--dry-run` to preview all fixes without modifying files.

After applying fixes, `a11y-check` re-analyzes and shows the updated score.

## GitHub Issues (Copilot fix PRs)

Use `--create-github-issues` to file a GitHub issue for every accessibility finding. When issues are assigned to **Copilot**, GitHub Copilot will automatically attempt to open a fix PR for each one — giving you a fully automated fix loop from static analysis to pull request.

Requires the [GitHub CLI](https://cli.github.com) (`gh`) to be installed and authenticated.

```bash
# Create one issue per finding, assigned to Copilot (default)
a11y-check . --create-github-issues

# Preview what would be created without filing anything
a11y-check . --create-github-issues --dry-run

# One issue per source file (groups all findings in that file)
a11y-check . --create-github-issues --github-group-by file

# One issue per rule (groups all occurrences of the same rule)
a11y-check . --create-github-issues --github-group-by rule

# Target a specific repo
a11y-check . --create-github-issues --github-repo owner/repo

# File issues without assigning to Copilot
a11y-check . --create-github-issues --no-github-assign-copilot

# Custom labels
a11y-check . --create-github-issues --github-labels "a11y,needs-fix,wcag"
```

When `--github-assign-copilot` is enabled (the default), each issue includes a **"For Copilot"** section with instructions that guide Copilot's fix PR. Issues also include the rule ID, severity, WCAG criteria, file path, line number, source snippet, and suggested fix — everything Copilot needs to produce a correct change.

### Combining with --fix

When `--fix` and `--create-github-issues` are both set, auto-fixes are applied first and GitHub issues are created only for the findings that couldn't be auto-fixed:

```bash
a11y-check . --fix --create-github-issues
```

### GitHub Issues options

| Option | Description |
|--------|-------------|
| `--create-github-issues` | Enable issue creation (requires `gh` CLI) |
| `--github-repo` | Repository in `owner/repo` format. Auto-detected from git remote when omitted |
| `--github-assign-copilot` / `--no-github-assign-copilot` | Assign issues to Copilot for automated fix PRs (default: on) |
| `--github-labels` | Comma-separated labels. Default: `accessibility,a11y` |
| `--github-group-by` | `diagnostic` (one issue per finding, default), `file`, or `rule` |

Use `--dry-run` (the same flag used for `--fix` preview) to see what issues would be created without calling the GitHub API.

## Trend tracking

Score tracking is **automatic** — every run records the score, grade, error count, and git commit hash to `.a11y-scores.json` in the project directory. Once you have history from previous runs, the output automatically shows a sparkline, delta from the last run, and a history table:

```
Score Trend:
  Change from last run: +4.2
  History: ▃▄▅▅▆▇

  Date                          Score  Grade  Errors  Δ
  2025-04-01T10:00:00Z          72.5   C      12      —
  2025-04-03T14:30:00Z          76.8   C      8       +4.3
  → now                          81.0   B-     5       +4.2
```

Use `--format json` to get machine-readable trend data. Use `--no-trend` to disable tracking.

## Per-view scoring

Use `--per-view` to score each SwiftUI `View` struct independently:

```bash
a11y-check . --per-view
```

This detects all `struct X: View` declarations and shows a score for each, sorted worst-first:

```
Per-View Scores:
  [███████░░░░░░░░░░░░░]  37.5 (F)  BadFormView  Views/FormView.swift:45-120  (11 errors)
  [████████████████████]  100.0 (A+) GoodFormView  Views/FormView.swift:5-43
  [████████████████████]  100.0 (A+) HomeView  Views/HomeView.swift:1-80
```

## SARIF output (GitHub Code Scanning)

Generate [SARIF](https://docs.oasis-open.org/sarif/sarif/v2.1.0/sarif-v2.1.0.html) output for GitHub code scanning. Issues appear as annotations directly on PR diffs:

```bash
a11y-check Sources/ --format sarif > results.sarif
```

Upload to GitHub in your workflow:

```yaml
- name: Run a11y-check
  run: a11y-check Sources/ --format sarif > results.sarif
- name: Upload SARIF
  uses: github/codeql-action/upload-sarif@v3
  with:
    sarif_file: results.sarif
```

> **Repository requirements.** The `upload-sarif` step works automatically on **public repositories** (no extra setup needed). For **private repositories**, GitHub Advanced Security (GHAS) must be enabled — without it the step fails with "Resource not accessible by integration". To enable GHAS on a private repo, go to **Settings → Security → Code security and analysis → Code scanning → Enable**. The rest of the workflow (PR score comment, artifact upload, Slack notification) works without GHAS regardless of repo visibility.

## Score badge

Generate an SVG badge showing your project's accessibility score:

```bash
# SVG badge file
a11y-check Sources/ --badge > a11y-badge.svg

# Or use a shields.io URL in your README (run a11y-check to get the score first)
```

Add to your README:

```markdown
![a11y score](a11y-badge.svg)
```

## Watch mode

Re-run analysis automatically when files change — useful during development:

```bash
a11y-check Sources/ --watch
```

Press `Ctrl+C` to stop. Each time a `.swift` file is modified, a11y-check re-runs and prints updated results.

## Report diff

Compare current results against a previous JSON report to see only **new** issues:

```bash
# Save a report
a11y-check Sources/ --format json > baseline-report.json

# Later, compare against it
a11y-check Sources/ --diff-report baseline-report.json
```

## Rule documentation generator

Generate a complete Markdown reference for all rules:

```bash
a11y-check --generate-docs > RULES.md
```

The generated document includes a summary table, grouping by WCAG criterion, and grouping by severity.

## Options

| Option | Description |
|--------|-------------|
| `paths` | File or directory paths to analyze (default: `.`) |
| `--format` | Output format: `terminal` (default), `json`, `xcode`, `html` |
| `--only` | Minimum severity: `info`, `warning`, or `error` |
| `--disable` | Comma-separated rule IDs to disable |
| `--config` | Path to `.a11ycheck.yml` config file (auto-detected if not specified) |
| `--diff` | Only report diagnostics on lines changed in the git diff |
| `--diff-base` | Git ref to diff against (default: `HEAD`). Use with `--diff` |
| `--list-rules` | Print all rules and exit |
| `--compact` | Suppress file path in output |
| `--min-score` | Minimum passing score (0–100). Exits with error code 1 if below threshold |
| `--lines` | Only check lines in a range, e.g. `50-120`. Comma-separated for multiple ranges: `10-30,80-100` |
| `--fix` | Automatically apply available fixes to source files |
| `--dry-run` | Show what `--fix` would change without modifying files |
| `--trend` / `--no-trend` | Score trend tracking (enabled by default). Use `--no-trend` to disable |
| `--per-view` | Show per-SwiftUI-View scores in addition to the overall score |
| `--baseline-save` | Save current issues as baseline (`.a11y-baseline.json`). Future `--baseline` runs only report new issues |
| `--baseline` | Filter out issues in the baseline — only new regressions are shown |
| `--badge` | Generate an SVG score badge to stdout |
| `--watch` | Watch for file changes and re-run analysis automatically |
| `--diff-report` | Compare against a previous JSON report — only new issues shown |
| `--generate-docs` | Generate Markdown rule documentation to stdout |
| `--base-path` | Strip this path prefix from all file paths in every output format (JSON, SARIF, HTML, terminal). Use `--base-path ${{ github.workspace }}` in GitHub Actions to show `PackageSources/MyView.swift` instead of the full runner path |
| `--create-github-issues` | Create a GitHub issue for each accessibility finding (requires `gh` CLI) |
| `--github-repo` | Repository in `owner/repo` format. Auto-detected from git remote when omitted |
| `--github-assign-copilot` / `--no-github-assign-copilot` | Assign issues to Copilot for automated fix PRs (default: on) |
| `--github-labels` | Comma-separated labels for created issues. Default: `accessibility,a11y` |
| `--github-group-by` | Group issues by `diagnostic` (default), `file`, or `rule` |

## Configuration file

Create a `.a11ycheck.yml` in your project root. a11y-check automatically finds it by walking up from the analysis path.

```yaml
# .a11ycheck.yml

# Override rule severities
severity_overrides:
  image-missing-label: warning    # downgrade from error
  hardcoded-color: info           # downgrade from warning

# Disable rules entirely
disabled_rules:
  - line-limit-1
  - fixed-font-size

# Allowlist mode: if non-empty, only these rules run
enabled_only: []

# Rule-specific options
options:
  min_touch_target: 44    # override small-touch-target threshold (default 24)
  contrast_ratio: 4.5     # WCAG AA contrast minimum
  assume_default_background: false  # default false; see below
  heading_fonts:          # extra font tokens heading-trait-missing treats as headings
    - brandJumbo
  heading_font_deny:      # font tokens it should never treat as headings
    - themeHeadingInline
  view_aliases:           # design-system wrappers -> the SwiftUI view they render
    IconView: Image
    NavigationButton: Button
  font_modifiers:         # extra modifiers that carry a font, beyond .font()
    - pulseFont

# Skip paths matching these patterns (directory scans and explicit file args)
exclude_paths:
  - "*/Generated/*"
  - "*/Pods/*"
  - "*Tests*"
```

### Design-system wrappers (`view_aliases`)

Rules only examine calls whose name is a SwiftUI type they know — `Image`, `Button`, `Toggle`,
`TextField` and so on. An app that wraps those in its own components is therefore invisible to
every rule, which is usually the single largest coverage gap. In one real codebase `IconView(`
appeared **437** times and `NavigationButton(` **206**, and no image or button rule ever looked
at them.

Map a wrapper to the view it renders and the existing rules see it unchanged:

```yaml
options:
  view_aliases:
    IconView: Image
    NavigationButton: Button
    CMSLinkButton: Link
```

Diagnostics name what you wrote — "IconView renders an image and is missing
`.accessibilityLabel()`" — and advice that does not apply to a wrapper is dropped, so an
`IconView` is never told to use `Image(decorative:)`.

#### A worked example

The configuration below is the one measured for a large design-system app, and it is a reasonable
starting point for any codebase that wraps SwiftUI:

```yaml
options:
  view_aliases:
    IconView: Image          # 437 call sites — the single biggest win
    NavigationButton: Button # 206
    CMSLinkButton: Link
    DSButton: Button
    AIButton: Button
    AsyncButton: Button
    IconButton: Button
```

What that produced on that app: `image-missing-label` 63 → 229 findings, `icon-button-missing-label`
3 → 34, `missing-accessibility-grouping` 31 → 176, `duplicate-button-label` 28 → 36. Hand-classifying
the new image findings put precision at roughly 99% once the two guards below were in place.

One name was removed from that list after measuring: `DSIcon`, which turned out to be a `UIView`
rather than a SwiftUI wrapper. It produced 16 findings of pure nonsense before the SwiftUI-import
guard caught it. Check the type before you add a name.

Expect to pair the first run with `--baseline-save`, so the existing surface is recorded and only
new regressions report while the backlog is worked down separately.

Three things worth knowing before you add aliases:

- **Alias SwiftUI wrappers only.** If the name is a `UIView` subclass the rules will read UIKit
  code as if it were SwiftUI and report nonsense. Check the type before adding it.
- **You cannot shadow a built-in.** `Image: Button` is ignored; a name the rules already know
  always resolves to itself.
- **An alias to an unknown type is dropped** when the config is parsed, so a typo on the
  right-hand side fails quietly rather than silently matching nothing.

Two things happen automatically so that aliasing does not flood you with false positives.

**Tokens that carry their own label are not reported.** A design system often keeps the accessible
name beside the token rather than at the call site:

```swift
public var a11yLabel: String? {
    switch self {
    case .errorFill: return Localized.errorImageText
    default:         return nil      // every other icon is unlabelled
    }
}
```

`IconView(.messaging(.errorFill))` is already announced; `IconView(.utilities(.externalLink))` is
not, and nothing at either call site says which. A cross-file pre-pass indexes the case names that
a property called `a11yLabel`, `accessibilityLabel`, `accessibilityText`, `altText` or `a11yText`
returns a value for, and aliased wrappers naming one of them are skipped. The index is built across
every path in the run before any file is analysed, because the catalogue usually lives in a
different package from the call sites.

**Aliases are ignored in files that do not import SwiftUI.** The same name is often a `UIView`
elsewhere in a project, and reading UIKit as SwiftUI reports nonsense.

Measured on one app, these two guards took aliasing from 218 new `image-missing-label` findings at
78% precision to 166 at roughly 99%: 33 labelled-token reports and 16 UIKit reports went away.

### Custom typography modifiers (`font_modifiers`)

A design system usually ships its own typography modifier, and often takes the font as an
initialiser argument rather than a modifier at all:

```swift
PSText("Section title", font: .headingXXL)   // font as an argument
Text("Section title").pulseFont(.headingXXL) // custom modifier
```

Neither is `.font()`, so neither was visible to the font rules. Name the modifier and both forms
are read:

```yaml
options:
  font_modifiers:
    - pulseFont
  view_aliases:
    PSText: Text
```

`font` is always included, which is what makes the `PSText(_, font:)` form work — the same names
are used as modifier names **and** as initialiser argument labels. Only the view's own arguments
are read, so a font passed to a child inside a trailing closure does not make its parent look
like a heading.

Pair this with `view_aliases`: the alias makes the rules look at the wrapper at all, and
`font_modifiers` tells them where its font lives. Setting one without the other usually finds
nothing.

### How a form control is judged to have a label

`picker-missing-label` and its siblings accept a label from any of the places SwiftUI puts one:

| Form | Recognised |
|---|---|
| `Picker("Question", selection: $q)` | leading argument, literal or expression |
| `Picker(viewModel.title, selection: $q)` | leading argument that is an expression — an unreadable label is not an absent one |
| `Picker(selection: $q) { … } label: { Text(t) }` | `label:` trailing closure |
| `Picker(selection: $q, content: { … }, label: { … })` | explicit `label:` argument |
| `Menu { Picker("", selection: $q) } label: { … }` | named by the enclosing `Menu` |
| `.accessibilityLabel("Question")` | explicit |

The `label:` closure form was missed until recently, and it was the entirety of the rule's output
on one real app: a single finding, on a correctly labelled `Picker`. Emptiness is judged on the
closure body, so `label: { EmptyView() }` counts as present and only a closure with no statements
is reported.

A label closure establishes the **accessible name** (4.1.2). It does not establish that the label
is *visible* (3.3.2) — `.labelsHidden()` hides it and a `.segmented` picker never renders one —
which is a narrower check that has not been measured yet.

### How heading fonts are recognised

`heading-trait-missing` has to decide whether a `Text`'s font is a heading style. Most apps do not
use Apple's styles for headings — they have their own type scale — so matching works on the
**leading token** of the `.font()` argument, in this order:

1. `heading_font_deny` — never a heading. Deny beats allow.
2. `heading_fonts` — always a heading.
3. Apple's built-ins: `.title`, `.title2`, `.title3`, `.largeTitle`, `.headline`.
4. A name containing `heading`, `header`, `title`, `headline`, or `display` — `.themeHeadingXL`,
   `.appTitleLarge`, `.dsHeading2` all match with no configuration.

**Where the font is read from matters as much as the token.** Knowing the token names is not
enough if the font never arrives through `.font()`. Three forms are read:

| Form | Needs config? |
|---|---|
| `Text("T").font(.headingXL)` | no |
| `PSText("T", font: .headingXL)` | `view_aliases: {PSText: Text}` |
| `Text("T").pulseFont(.headingXL)` | `font_modifiers: [pulseFont]` |

In one real app the second form appeared **804** times, the third **307**, and
`.font(.heading…)` **zero** times — so the rule reported no headings at all until both keys were
set, despite already understanding every token name involved. If a codebase wraps its text
component, check which form it uses before concluding the rule has nothing to find.

**`display` is ambiguous, and it stays in the list.** Two unrelated things are spelled the same
way: a *type-scale tier* called display (oversized numerals and hero figures — CVS Pulse runs
`heading*` at 16–36pt weight 500–600 against `display*` at 32–56pt weight 400, so its display
tiers are larger *and* lighter), and a *typeface* name (`SF Pro Display` is the companion to
`SF Pro Text`, so `sfProDisplayMedium` says nothing about tier).

The fragment was removed on that reasoning and then put back, because the defect backlog settled
it. Of the 5 findings the removal silenced on one app, **2 were ticketed heading defects** whose
fix PR adds `.isHeader` to exactly the reported line: `Text(storeInfo.address.fullAddress)` at
`.sfProDisplayMedium` — 14pt, and in a store card the address *is* the card's heading — and a
filter category label at `.sfProDisplayLarge`. Judging 14pt "too small to be a heading" inverted
the answer.

A design system whose display tier genuinely is a numeral scale says so per repository, which is
what `heading_font_deny` is for:

```yaml
heading_font_deny: [displayXS, displayS, displayM, displayL]
```

That is the right scope, because the same word means a heading tier in one app and a typeface in
another.

**Subheadings count as headings.** `.subheadline`, `.subtitle`, `.themeSubheadingM` and
`subHeaderL` all report. WCAG 1.3.1 asks for anything that appears to be a heading to be marked up
as one, and it makes no exemption for subordinate headings — a section subheader that never reaches
the Rotor is the defect this rule exists to catch.

Only the leading token counts, so `.themeHeadingL.weight(.bold)` reads as `themeHeadingL`, and
`.custom("AetnaSans", size: 17)` reads as `custom` and is never a heading. `Font.largeTitle` and
`.largeTitle` are equivalent.

#### Fonts passed in by variable

A font held in a property or an init parameter is resolved to the token it holds before any of the
above is applied, because the variable's **name is not evidence of its tier** — and it misleads in
both directions. In one real component `subtitleFont` holds `.themeParagraphXS`; across components
in the same app `titleFont` holds a heading token in one and a paragraph token in another:

```swift
struct InformationBannerView: View {
    let titleFont: Font
    let subtitleFont: Font
    // the stored properties carry no initialiser — the fonts only appear in the signature
    init(titleFont: Font = .themeHeadingM, subtitleFont: Font = .themeParagraphXS) { … }

    var body: some View {
        Text(title).font(titleFont)        // -> .themeHeadingM,     reports
        Text(subtitle).font(subtitleFont)  // -> .themeParagraphXS,  does not
    }
}
```

`let`/`var` initialisers, single-expression computed properties, and function or init parameter
defaults are all resolved, including through one level of member access (`viewModel.titleFont`).
Resolution is per file and follows one level of indirection. When one file declares the same name
with two *different* fonts — two components that each have a `titleFont` — there is no way to tell
which applies at a given call site, so the name is left unresolved and falls back to the heuristic
rather than borrowing one component's type scale for the other's text.

Reach for the two config keys when your type scale uses a name the heuristic cannot infer
(`heading_fonts: [brandJumbo]`) or applies a heading-named token to text that is not a heading
(`heading_font_deny: [themeHeadingInline]`).

### Colour and contrast resolution

`color-contrast-insufficient` needs to resolve both colours to compute a ratio. It understands:

- system colours (`.white`, `Color.black`, …), `Color(red:green:blue:)`, `Color(white:)`, `Color(hue:saturation:brightness:)`, and hex
- asset catalog colours by name, including their dark-mode and Increase Contrast variants, each appearance checked separately
- **colours held in a file-local `let`/`var`** — `.foregroundColor(darkGreen)` is resolved through the declaration of `darkGreen`, so storing a colour in a property no longer hides it from the check

`assume_default_background` (**default `false`**) compares a text view that sets a foreground colour but has **no background anywhere up the view tree** against the system background — white in light mode, black in dark. That catches the most common real failure, such as `.foregroundColor(.black)` being invisible in Dark Mode.

It is off by default because the assumption is wrong whenever a background exists but cannot be read, and a false `error` costs more than a miss. Turn it on for codebases built from self-contained views with literal colours; leave it off where text is drawn over images, gradients, or styles. Diagnostics from the assumption always say `assumed system background`, so they are easy to filter either way.

The rule distinguishes *no background* from *a background it cannot evaluate*, and only assumes in the first case. It stays silent when:

- a `.background(…)` exists but is not a colour — a `LinearGradient`, `.ultraThinMaterial`, an `Image`, a `Shape`
- the view or anything enclosing it carries `.buttonStyle(…)` other than `.plain` or `.borderless`, `.listRowBackground(…)`, or `.toolbarBackground(…)`, all of which paint a fill with no `.background` modifier to inspect

Backgrounds are also found on **any** enclosing view, not only `VStack`-style containers, so `Button { Text("x").foregroundColor(.white) }.background(Color.blue)` is evaluated against the button's real background rather than an assumed one.

`hardcoded-color` skips a chain that pins **both** the foreground and the background:

```swift
Image(systemName: "xmark.circle.fill")
    .foregroundColor(.white)
    .background(Color.black)   // not flagged — the pair is appearance-independent
```

White on black renders as white on black in either appearance, so "may not adapt to Dark Mode" does not apply. Whether the pair is legible is `color-contrast-insufficient`'s job, and it checks exactly that case.

More generally, a fixed foreground is not reported when **any deliberate backdrop** sits behind it — a colour, a `LinearGradient`, a material, or a `ButtonStyle`'s fill — on the view's own chain or on any enclosing view. Once the developer has pinned what is behind the text, Dark Mode adaptation is not the issue.

Two things still are reported:

- a colour pinned on its own, such as a lone `.foregroundColor(.black)`
- a fixed foreground over an appearance-**following** surface such as `Color(.systemBackground)`, `Color.primary`, or `Color(.label)` — the case where the surface flips and the text disappears

`exclude_paths` apply to **directory scans and explicit file arguments**. File paths are matched relative to the current working directory (after resolving `.` / `..` and stripping a leading `./`), so `a11y-check --baseline ./Sources/Generated/Auto.swift` honors the same globs as `a11y-check Sources/`.

CLI flags (`--disable`, `--only`) are applied on top of the config file.

## Inline suppression

Suppress specific diagnostics directly in your source code:

```swift
// Suppress a specific rule on this line
Image(systemName: "star") // a11y-check:disable image-missing-label

// Suppress multiple rules
Image(systemName: "star") // a11y-check:disable image-missing-label, image-label-contains-role

// Suppress all rules on this line
Image(systemName: "star") // a11y-check:disable

// Suppress on the next line
// a11y-check:disable-next-line image-missing-label
Image(systemName: "star")
```

A note placed after the rule IDs is fine — only the leading rule-ID-shaped token of each
comma-separated piece is read:

```swift
// a11y-check:disable-next-line sheet-focus-return  (focus restored via a Combine publisher)
.alert(…)
```

### Whole-file suppression

For a file where a rule does not apply at all — generated code, a vendored sample, a debug
screen that `exclude_paths` does not match by name:

```swift
// a11y-check:disable-file image-missing-label

// Several rules
// a11y-check:disable-file image-missing-label, heading-trait-missing

// Every rule in the file — use sparingly
// a11y-check:disable-file
```

This is position-independent: the directive says "file", so it reads the same wherever it sits
rather than depending on being above the code it covers.

Every run reports what directives removed, so a quieter report is never mistaken for a cleaner
codebase:

```
note: suppressed 16 findings by inline directives (16 from SwiftLint comments)
```

It goes to stderr, so `--format json` and `--format sarif` payloads on stdout stay clean.

Prefer fixing the code where you can. `.accessibilityHidden(true)` and `Image(decorative:)` make
the intent true for VoiceOver as well as quiet for the linter; a suppression only does the second.

### SwiftLint directives

SwiftLint ships two accessibility rules, and both have an exact counterpart here:

| SwiftLint | a11y-check |
| --- | --- |
| `accessibility_label_for_image` | `image-missing-label` |
| `accessibility_trait_for_button` | `tap-gesture-missing-button-trait` |

A line-scoped SwiftLint directive for one of those — `:next`, `:this` or `:previous` — is honoured
here too, so a project that already declared the intent for SwiftLint does not have to restate it:

```swift
// swiftlint:disable:next accessibility_label_for_image
Image("brand_mark")
```

The directive covers the whole statement it targets, not one line, because the two tools report at
different points in a view chain: SwiftLint flags `accessibility_trait_for_button` at the view and
a11y-check flags it at the `.onTapGesture` further down.

A **closed** region — `disable` … `enable` — is honoured too, since it is a bounded, deliberate
declaration:

```swift
// swiftlint:disable accessibility_trait_for_button
VStack { … }
// swiftlint:enable accessibility_trait_for_button
```

An **unclosed** `disable` with no matching `enable` is *not* inherited: it can silence a whole
file, and `a11y-check:disable-file` is the explicit way to say that.

## Xcode integration

There are two ways to run a11y-check in Xcode. Pick whichever fits your project:

| | **Build Plugin (SPM)** | **Run Script** | **Standalone audit project** |
|---|---|---|---|
| **How it works** | Add the package as an SPM dependency — the plugin runs automatically | Add a shell script build phase that calls the Homebrew binary | A separate project that compiles nothing and only runs the scan |
| **Requires Homebrew** | No — SPM builds the tool from source | Yes | No — point it at any binary |
| **Errors fail the build** | Yes — errors block the build | No — `|| true` lets the build continue | No — never fails |
| **Builds your app** | Yes | Yes | **No** |
| **Touches your project files** | Yes | Yes | **No** |
| **Best for** | Strict enforcement, CI pipelines | Development, gradual adoption | **Reviewing an existing codebase for false positives before deciding what to enforce** |

Both approaches show accessibility issues inline in Xcode's editor and Issue Navigator.

### Option A: Build Plugin (SPM)

Add `a11y-check` as a package dependency and attach the build plugin to your target.

**In `Package.swift`:**

```swift
dependencies: [
    .package(url: "https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git", branch: "main"),
],
targets: [
    .target(
        name: "MyApp",
        plugins: [
            .plugin(name: "A11yCheckBuildPlugin", package: "a11y-check"),
        ]
    ),
]
```

**In Xcode (without `Package.swift`):**

1. File → Add Package Dependencies
2. Enter `https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git`, set branch to `main`
3. Select your target → Build Phases → expand **Run Build Tool Plug-ins** → click **+** → select `A11yCheckBuildPlugin` → click **Add**

Build your project. Accessibility errors and warnings appear inline. **Errors will fail the build** — fix them or use [inline suppression](#inline-suppression) to silence specific diagnostics. To downgrade a rule from error to warning, use a [`.a11ycheck.yml` config file](#configuration-file) with `severity_overrides`.

### Option B: Run Script

Install via Homebrew, then add a Run Script build phase. Errors appear inline but **don't block the build**.

**1. Install a11y-check:**

```bash
brew install cvs-health/ios-swiftui-accessibility-techniques/a11y-check
```

**2. Add the Run Script build phase:**

1. In Xcode, select your target → **Build Phases** → **+** → **New Run Script Phase**
2. Name the phase **a11y-check** (double-click the title)
3. Add this script:

   ```bash
   /opt/homebrew/bin/a11y-check "${SRCROOT}/YourAppName" --format xcode || true
   ```

   Replace `YourAppName` with the folder containing your Swift source files. `${SRCROOT}` is the directory containing your `.xcodeproj`.

4. **Uncheck** "Based on dependency analysis" — otherwise Xcode may cache old results
5. In Build Settings, search for **"User Script Sandboxing"** and set it to **No** — otherwise Xcode blocks the script from reading your source files
6. Build your project

The `|| true` at the end means accessibility errors show inline but don't stop the build. Remove `|| true` if you want errors to fail the build.

> **Important: use the full path to the binary.** Xcode build scripts run with a minimal `PATH` that won't find `a11y-check` by name alone. Always use `/opt/homebrew/bin/a11y-check` (or run `which a11y-check` to find your path).

### Performance: scope the scan

Scanning your entire source tree can take **30–60+ seconds** on large projects. Scope the path to keep builds fast:

```bash
# Slow — scans everything
/opt/homebrew/bin/a11y-check "${SRCROOT}" --format xcode || true

# Better — scope to your source directory
/opt/homebrew/bin/a11y-check "${SRCROOT}/YourAppName" --format xcode || true

# Fastest — scan specific files
/opt/homebrew/bin/a11y-check "${SRCROOT}/YourAppName/Views/ProfileView.swift" --format xcode || true
```

You can also exclude paths using an [`.a11ycheck.yml` config file](#configuration-file) with `exclude_paths`. Those patterns apply to directory scans **and** to explicit file arguments.

### Option C: Standalone audit project

Both options above attach to a real target, so you have to **build the app** to see findings. For
a first pass over an existing codebase that is the wrong trade: minutes per look, and an edit to
`project.pbxproj` that you will want to revert.

[`Examples/XcodeAuditProject`](Examples/XcodeAuditProject) is a ready-made project for that case.
It is an aggregate target running one script — it compiles nothing, touches no file in the repo
being scanned, and finishes in about the time the scan takes. Findings land in the Issue
Navigator and click through to the real source.

```
cp -R Examples/XcodeAuditProject ~/my-audit
cp "$(which a11y-check)" ~/my-audit/bin/
open ~/my-audit/a11y-check.xcodeproj     # then press ⌘B
```

Scope and target it with `A11Y_REPO`, `A11Y_SCOPE`, `A11Y_BIN` and `A11Y_CONFIG` — see that
folder's README, which also covers three mistakes that each produce a **silent** wrong answer:
passing `--base-path` (Xcode needs absolute paths, or the navigator stays empty), printing
`error:` from a script that exits 0 (Xcode adds one spurious issue of its own — keep it, rather than
flattening every finding to a warning and losing the severity colours), and auditing with a stale
binary (fewer findings, looks fine).

Use this to decide what to enforce; use Option A or B to enforce it.

### Keeping the binary up to date

If you use the Run Script approach, the Homebrew binary may become outdated. To update to the latest release:

```bash
brew update && brew upgrade a11y-check
```

If you installed with `--HEAD`, `brew upgrade` leaves you on `main`, not a release. Update `main` with `brew upgrade --fetch-HEAD a11y-check`, or switch to releases once:

```bash
brew uninstall a11y-check && brew install cvs-health/ios-swiftui-accessibility-techniques/a11y-check
```

Check your version with:

```bash
a11y-check --version
# Example output: 0.8.1 (3d70635 2026-12-10)
```

### Troubleshooting

**"Tap remote mismatch" error:**  
If you previously installed with `file://$PWD` and now see `file:///... != https://...`, fix it with:

```bash
brew tap --force cvs-health/ios-swiftui-accessibility-techniques https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git
```

**"already installed, it's just not linked":**  
Run `brew link cvs-health/ios-swiftui-accessibility-techniques/a11y-check` to link the binary.

**"Error: invalid option: --HEAD":**  
`brew reinstall` does not support `--HEAD`. To update a `--HEAD` install, use `brew upgrade --fetch-HEAD a11y-check`, or uninstall and install again:

```bash
brew uninstall a11y-check
brew install --HEAD cvs-health/ios-swiftui-accessibility-techniques/a11y-check
```

**"No such file or directory" during install:**  
If `brew install` fails with `Dir.chdir` or "no such file or directory", the local tap has a stale formula. Re-tap from GitHub:

```bash
brew untap cvs-health/ios-swiftui-accessibility-techniques
brew tap cvs-health/ios-swiftui-accessibility-techniques https://github.com/cvs-health/ios-swiftui-accessibility-techniques.git
brew install cvs-health/ios-swiftui-accessibility-techniques/a11y-check
```

**Old version after update:**  
If `a11y-check --version` shows an old version (e.g. `0.1.0` without a commit hash), run `brew list --versions a11y-check`. `HEAD-<commit>` means a `--HEAD` install, which `brew upgrade` leaves alone. Switch to releases:

```bash
brew uninstall a11y-check && brew install cvs-health/ios-swiftui-accessibility-techniques/a11y-check
```

**No annotations in Xcode (Run Script):**  
Most likely **User Script Sandboxing** is enabled, which blocks the script from reading your source files. Go to Build Settings → search "User Script Sandboxing" → set to **No**.

If that doesn't fix it, debug by temporarily changing the Run Script to write output to a file:

```bash
echo "SRCROOT=${SRCROOT}" > /tmp/a11y-check-debug.log
ls "${SRCROOT}/YourAppName" >> /tmp/a11y-check-debug.log 2>&1
/opt/homebrew/bin/a11y-check "${SRCROOT}/YourAppName" --format xcode >> /tmp/a11y-check-debug.log 2>&1
echo "EXIT CODE: $?" >> /tmp/a11y-check-debug.log
```

After building, run `cat /tmp/a11y-check-debug.log` in Terminal. If you see "Operation not permitted", User Script Sandboxing is still on. Once it's working, switch the Run Script back to the normal command so Xcode can see the output.

### Output format

The `--format xcode` output uses the format Xcode expects for inline annotations:

```
/path/to/File.swift:42:13: error: [rule-id] Message text [WCAG X.Y.Z]
/path/to/File.swift:58:9: warning: [rule-id] Message text [WCAG X.Y.Z]
```

Xcode picks these up automatically and displays them in both the source editor (inline) and the Issue Navigator (left panel).

## HTML report

Generate a self-contained HTML report for sharing with teams or compliance reviews:

```bash
a11y-check Sources/ --format html > accessibility-report.html
```

The report includes:

- **Summary banner** with error, warning, and info counts
- **WCAG 2.2 conformance table** showing pass/fail for each criterion, linked to the WCAG spec
- **By-file detail** with expandable sections for each file's issues
- **By-rule summary** showing issue counts per rule

### Code snippets and fix suggestions

Every diagnostic in the report shows three things to help you understand and fix the issue:

1. **Bad code** — a dark code block showing the offending line (highlighted in red) with one line of context above and below, with line numbers.
2. **Fix suggestion** — a green "Fix:" badge with a specific action, e.g. *"Add a visible Text("First Name") above the field and .accessibilityLabel("First Name")"*.
3. **Corrected code** — a green code block showing the suggested fix applied to the original code. For form control labels, this includes both the visible `Text` label inserted above the field and the `.accessibilityLabel()` modifier appended below.

This makes the report actionable — developers can see exactly what's wrong, why, and how to fix it without needing to look anything up.

### Generate via AI (MCP)

If you have the [MCP server](#mcp-cursor--ai-assistants) set up, ask your AI assistant:

> "Generate an HTML accessibility report for this project"

The AI runs `a11y-check . --format html > accessibility-report.html` in the terminal and opens the report in your browser.

## CI integration

### GitHub Actions

A ready-to-use workflow is included at [`a11y-check/.github/workflows/a11y-check.yml`](.github/workflows/a11y-check.yml). It:

1. Builds a11y-check from source
2. Runs the accessibility check
3. Posts the score as a **PR comment** with score, grade, error/warning counts, and a collapsible section listing every violation with file path, line number, rule ID, WCAG criterion, impact level, and fix suggestion — all relative paths (no runner prefixes) thanks to `--base-path`
4. Uploads both an HTML report (`a11y-report.html`) and the raw JSON (`a11y-results.json`) as an artifact — open the HTML for a human-readable view
5. Fails the job if the score is below the configurable threshold

Copy it to your repo's `.github/workflows/` directory. Set the `MIN_SCORE` and `PATHS` environment variables at the top of the file.

Alternatively, use a simpler inline step:

```yaml
- name: Checkout repo
  uses: actions/checkout@v4
- name: Build a11y-check
  run: cd a11y-check && swift build -c release && echo "$(pwd)/.build/release" >> $GITHUB_PATH
- name: Accessibility check
  run: a11y-check Sources/ --min-score 70
```

### Diff-only in CI (no new issues)

Only fail the build if the PR introduces new accessibility errors:

```yaml
- name: Accessibility check (changed files only)
  run: |
    a11y-check Sources/ --diff --diff-base origin/main --only error
```

### Baseline mode in CI

Save a baseline of known issues then only fail on **new regressions**:

```bash
# Once: save the current state as baseline (commit this file)
a11y-check Sources/ --baseline-save

# In CI: only new issues fail the build
a11y-check Sources/ --baseline
```

### HTML report as artifact

Generate both HTML (human-readable) and JSON alongside each other. Use `--base-path` to strip the runner workspace from file paths:

```yaml
- name: Generate accessibility reports
  run: |
    a11y-check Sources/ --base-path ${{ github.workspace }} --format html > a11y-report.html
    a11y-check Sources/ --base-path ${{ github.workspace }} --format json > a11y-results.json
- name: Upload reports
  uses: actions/upload-artifact@v4
  with:
    name: a11y-static-report
    path: |
      a11y-report.html
      a11y-results.json
```

Open `a11y-report.html` from the downloaded artifact for a formatted view with code snippets, fix suggestions, and a WCAG conformance table. The JSON is machine-readable and is used to drive the PR comment violation list.

The CLI exits with code **1** when any diagnostic has severity **error**, so the step fails the job.

## MCP (Cursor / AI assistants)

An [MCP server](mcp-server/README.md) is included so AI assistants like Cursor can run a11y-check through natural language — no terminal commands needed. The AI calls the tool behind the scenes, explains the results, and can fix the issues for you.

### Quick setup

1. Install a11y-check (Homebrew or build from source).
2. Install the MCP server dependencies:
   ```bash
   cd a11y-check/mcp-server && npm install && npm run build
   ```
3. Add to **Cursor Settings → Features → MCP → Edit config**:
   ```json
   {
     "mcpServers": {
       "a11y-check": {
         "command": "node",
         "args": ["/path/to/a11y-check/mcp-server/dist/index.js"]
       }
     }
   }
   ```
4. Restart Cursor.

See the [MCP server README](mcp-server/README.md) for full setup options including local builds and environment variables.

### What you can ask

Once the MCP server is running, ask your AI assistant things like:

- **"Check this project for accessibility issues"** — scans your source files and returns a summary of all issues found
- **"Run a11y-check on TextFieldsView.swift"** — check a specific file
- **"Which of those are the most critical to fix?"** — the AI explains severity and WCAG impact
- **"Fix the textfield-missing-label issues"** — the AI edits your code to add the missing labels
- **"List all the a11y rules"** — shows all 48 rules with descriptions and WCAG criteria
- **"What WCAG criteria does this project fail?"** — the AI interprets the results and maps them to compliance requirements
- **"What's the accessibility score for this project?"** — runs `a11y-check .` and explains the WCAG 2.2 score breakdown
- **"Score ProfileView.swift"** — runs the check on a single file and highlights what to fix based on the score
- **"Generate an HTML accessibility report for this project"** — the AI runs `a11y-check . --format html > accessibility-report.html` in the terminal, then opens the report in your browser. The report includes a WCAG conformance table, per-file breakdown with code snippets and fix suggestions, and per-rule summary — ready to share with your team or compliance reviewers.

The full loop — detect, understand, fix, report — happens conversationally without leaving the editor.

## Rules

a11y-check includes 48 rules across these categories:

| Category | Rules | WCAG | Impact |
|----------|-------|------|--------|
| **Images** | `image-missing-label`, `image-label-contains-role` | 1.1.1 | Critical, Minor |
| **Headings** | `heading-trait-missing`, `fake-heading-in-label` | 2.4.6, 1.3.1 | Serious, Serious |
| **Color & contrast** | `hardcoded-color`, `color-contrast-insufficient` | 1.4.3 | Minor, Serious |
| **Dynamic type** | `fixed-font-size`, `line-limit-1` | 1.4.4 | Serious, Serious |
| **Focus** | `sheet-focus-return` | 2.4.3, 2.1.2 | Serious |
| **Page titles** | `missing-navigation-title` | 2.4.2 | Serious |
| **Links** | `generic-link-text`, `button-used-as-link` | 2.4.4, 4.1.2 | Serious, Serious |
| **Touch targets** | `small-touch-target` | 2.5.8 | Serious |
| **Buttons** | `button-label-contains-role`, `icon-button-missing-label`, `visually-disabled-not-semantic` | 4.1.2 | Moderate, Critical, Serious |
| **Accessibility value** | `value-contains-role` | 4.1.2 | Moderate |
| **Accessibility label** | `label-contains-role` | 4.1.2 | Serious |
| **Label in Name** | `label-in-name` | 2.5.3 | Serious |
| **Traits** | `tap-gesture-missing-button-trait` | 4.1.2 | Critical |
| **Toggles** | `toggle-missing-label` | 4.1.2 | Critical |
| **Form controls** | `textfield-missing-label`, `texteditor-missing-label`, `slider-missing-label`, `stepper-missing-label`, `picker-missing-label`, `picker-style-missing-accessibility` | 4.1.2 | Critical |
| **Accessibility hidden** | `hidden-parent-with-controls`, `hidden-label-text` | 4.1.2, 1.3.1 | Critical, Serious |
| **Animation** | `animation-missing-reduce-motion` | 2.2.2 | Moderate |
| **Tab views** | `tabview-missing-label` | 4.1.2, 2.4.2 | Serious |
| **Input purpose** | `input-missing-purpose` | 1.3.5 | Moderate |
| **Gestures** | `gesture-missing-alternative`, `draggable-missing-accessibility-action` | 2.1.1, 2.5.1, 2.5.7 | Serious, Serious |
| **Reading Order / Grouping** | `missing-accessibility-grouping`, `zstack-order-confusing`, `sort-priority-overused`, `sort-priority-negative`, `button-group-missing-container-label` | 1.3.1, 1.3.2, 2.5.1, 2.1.1 | Minor, Minor, Moderate, Serious, Moderate |
| **Timing** | `auto-dismiss-no-control` | 2.2.1 | Moderate |
| **Orientation** | `orientation-lock` | 1.3.4 | Serious |
| **Video / Audio** | `video-audio-autoplay` | 1.4.2 | Serious |
| **Motion Actuation** | `motion-actuation-missing-alternative` | 2.5.4 | Serious |
| **Context Changes** | `input-triggers-context-change` | 3.2.2 | Moderate |
| **Hints** | `missing-accessibility-hint`, `hint-describes-action-method` | 3.3.2 | Moderate, Minor |

The **tap-gesture-missing-button-trait** rule accepts `.isLink` as well as `.isButton` — either announces an interactive role, and `.isLink` is the accurate one for a tap that opens a URL — and honours `.accessibilityRemoveTraits([.isButton])` as the author deliberately opting out. It reads the older `.accessibility(addTraits:)` API too. Beyond that it automatically skips three patterns:

- **Keyboard-dismiss gestures**, where the closure's only statement is `hideKeyboard()`, `dismissKeyboard()`, `endEditing(...)`, or `resignFirstResponder()`. These are background dismiss gestures, not interactive controls.
- **A trait on an enclosing container.** An accessibility modifier on a container applies to the element that container produces, so `.accessibilityAddTraits(.isButton)` on a `VStack` reaches a tap inside it — whether `.accessibilityElement(children: .combine)` collapses the subtree into one element or the trait propagates to the children. The search deliberately stops at `sheet`, `fullScreenCover`, `popover`, `alert`, `confirmationDialog` and `contextMenu`, because a trait on the presenting view says nothing about a tap inside the screen it presents.
- **`makeBody(configuration:)` on a native control's style** — `DisclosureGroupStyle`, `ButtonStyle`, `PrimitiveButtonStyle`, `ToggleStyle`, `MenuStyle`. The control being styled already carries the role and the state: a `DisclosureGroup` announces "Collapsed, Double-tap to expand", a `Toggle` announces its value. A tap there is wiring the style back to `configuration`, and adding `.isButton` would talk over what the framework supplies. The exemption is scoped to those style protocols, so an unrelated type that happens to define a `makeBody` still has to announce its own role.

For any other tap gesture you believe is a false positive, use inline suppression:

```swift
// a11y-check:disable-next-line tap-gesture-missing-button-trait
.onTapGesture { ... }
```

The **hidden-label-text** rule catches the opposite mistake to `hidden-parent-with-controls`:
hiding a visible label so VoiceOver stops saying it twice. Moving the label onto the control with
`.accessibilityLabel` and hiding the visible copy reads like a de-duplication fix, but it deletes
content from the accessibility tree that is still on screen — swiping past the form skips it,
Voice Control users cannot say it, and nothing is left if the control's label later changes. The
web has the same duplication (`<label for>` names the input *and* stays readable as text, and
`aria-describedby` is spoken on focus as well) and does not hide anything to avoid it. Hearing a
label twice is not a WCAG failure; hiding it is, under 1.3.1 Info and Relationships.

To keep the rule to text that is genuinely a label, it fires only when the text is wordy —
more than one word, or a literal longer than three characters — and skips four cases:

- **Short decorative text**, so badge counts (`Text("3")`) and bullet glyphs are left alone.
  These are the legitimate use, and the repository's own demo page relies on it.
- **Text inside an `.accessibilityElement(children: .combine)` or `.ignore` ancestor**, where the
  child is not an element of its own and hiding it changes nothing observable.
- **`.strikethrough()` text.** A struck-through price read aloud claims to *be* the price, with
  nothing to convey the strikethrough, so hiding it and announcing the real price elsewhere is the
  better technique.
- **The content of a `.placeholder { ... }` overlay**, the common idiom for styling a `TextField`
  placeholder, where the field underneath already carries the name. This opens no hole: a field
  with a placeholder and no name of its own is reported by `placeholder-only-label` at critical.

An expression the checker cannot resolve (`Text(Localized.legalSex)`) counts as wordy, because a
localised field label is far more common than a localised glyph.

The **animation-missing-reduce-motion** rule reports only the motion WCAG 2.2.2 actually
reaches: content that starts on its own and then either never stops or runs past five seconds.
Two signals, both decidable from source:

- **Endless repetition** — `repeatForever`, or `repeatCount:` with an infinity. Resolved through
  a file-local constant, so a spinner that names its animation (`.animation(spinning ?
  foreverAnimation : .default, value:)`) is still caught.
- **Auto-started and long** — a `withAnimation` inside `onAppear` or `task` whose `duration:`
  resolves to more than five seconds, following an identifier through a `let` or an
  init-parameter default.

Everything else is left alone. A brief user-initiated transition — a selection toggle, a
`scrollTo`, an accordion, a load-state swap — fails no criterion, and `withAnimation` is
imperative, so its mere presence is close to the worst available signal. Known limits, both of
which under-report rather than invent: an animation re-triggered by a repeating `Timer` is
endless in effect but is not traced, and the auto-start signal is not applied to `.animation()`,
whose trigger is a state change rather than a lexical position. A file that mentions
`reduceMotion` anywhere is skipped entirely.

Note that SwiftUI does **not** disable `.animation()` under Reduce Motion on your behalf — the
check has to be explicit.

The **fixed-font-size** rule skips a size driven by a `@ScaledMetric` property, which is the
sanctioned way to get a custom size that tracks Dynamic Type:

```swift
@ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 16
// …
Image(systemName: "star").font(.system(size: iconSize))   // not reported
```

`relativeTo:` is optional — without it the metric is relative to `.body` — so its absence is not
evidence the value is fixed. The exemption resolves the *declaration*, not the name, and applies
only to an argument labelled `size:` or `ofSize:`, so a literal is still reported when some other
property in the same view happens to be scaled. It covers `.system`, `.custom` and the
`Font(UIFont.systemFont(ofSize:))` spelling alike, including arithmetic such as
`size: iconSize * 1.5`.

The **input-missing-purpose** rule only flags TextFields when it can infer a specific `UITextContentType` from the field's label, placeholder, or binding name — for example, a field labeled "Email" gets flagged with a suggestion to add `.textContentType(.emailAddress)`. TextFields for generic input (task names, folder names, notes, search queries, etc.) are silently skipped because there is no standard content type for them and flagging them would be a false positive. SecureFields are always flagged since they almost always need `.textContentType(.password)` or `.textContentType(.newPassword)`.

The **textfield-missing-label** rule catches two problems:
- **Error:** TextField/SecureField with an empty `""` label and no `.accessibilityLabel()` — VoiceOver users won't know what to enter.
- **Warning:** TextField/SecureField using placeholder text as its label (e.g. `TextField("First Name", text: $name)` without a `prompt:` parameter or `.accessibilityLabel()`). Placeholder text disappears when the user starts typing and renders in low-contrast gray, failing both WCAG 3.3.2 (Labels or Instructions) and 1.4.3 (Contrast). Use a visible `Text` label above the field, or use the `prompt:` parameter to separate the placeholder from the label.

The **texteditor-missing-label** rule flags a `TextEditor` with no accessible name. `TextEditor` has no title or placeholder parameter, so a bare `TextEditor(text:)` is announced only as "text view" plus its contents — a `Text` above it, or one overlaid as a fake placeholder, does not name it. It credits the same patterns as `textfield-missing-label` (`.accessibilityLabel()` on the editor, a following statement, or an enclosing `LabeledContent("…")`), and has its own ID so it can be tuned with `severity_overrides` independently of the TextField rule.

The **color contrast** rule computes actual WCAG 2.x contrast ratios when both foreground and background colors can be resolved — including SwiftUI system colors (`.black`, `.white`, `.red`, etc.), `Color(red:green:blue:)` literals, hex patterns, and named colors from your `.xcassets` catalogs.

- **Dark mode & Increase Contrast variants:** when a `.xcassets` color set defines `dark` or `high-contrast` appearance entries, the rule checks the contrast ratio for each theme that is present. A diagnostic names the failing theme (e.g. _"…in Dark Mode…"_). Light-mode-only catalogs are unaffected.
- **Container backgrounds:** if a text view (e.g. `Text`) has no `.background` on its own modifier chain, the rule walks up to the nearest enclosing container (VStack, HStack, ZStack, ScrollView, List, etc.) and pairs against its `.background`. Sibling views' backgrounds are never paired.
- **Numeric large text:** `.font(.system(size: N))` is treated as large text (3.0:1 threshold) when `N ≥ 18`, or when `N ≥ 14` combined with a bold/semibold/heavy/black weight. Named styles (`.largeTitle`, `.title`, `.title2`, `.title3`) continue to be detected as before.
- **Runtime complement:** static analysis cannot reach dynamic or runtime-resolved colors. For full coverage, pair `a11y-check` with Xcode's [`performAccessibilityAudit(for: .contrast)`](https://developer.apple.com/documentation/xctest/xcuiapplication/4191487-performaccessibilityaudit) in your UI tests.

The **image-missing-label** and **missing-accessibility-grouping** rules automatically skip views inside `label:` closures (e.g., `Menu { } label: { HStack { Text("Sort") Image(systemName: "chevron.down") } }`). SwiftUI treats the entire `label:` closure content as a single accessibility element, so individual images don't need their own labels and HStacks don't need manual grouping.

The **orientation-lock** rule flags code that restricts the app to a single orientation (portrait-only or landscape-only). Users with mounted devices (e.g. wheelchair mounts) may not be able to rotate their device. The rule checks `supportedInterfaceOrientations` overrides and `requestGeometryUpdate` calls. It does not flag code that returns `.all` or `.allButUpsideDown`.

The **missing-accessibility-hint** rule flags interactive elements with complex gestures (`onLongPressGesture`, `onDrag`, `onDrop`, `contextMenu`, `swipeActions`, `DragGesture`, `LongPressGesture`) that lack an `.accessibilityHint()`. Hints tell VoiceOver users what will happen when they activate the element. Standard tap actions and buttons don't need hints since their behavior is obvious from the label.

The **hint-describes-action-method** rule flags `.accessibilityHint()` values that describe how to interact instead of what happens. VoiceOver already announces the gesture (e.g. "double tap to activate"), so hints like "Double tap to add to cart" are redundant. Rewrite hints in third-person declarative form:
- Bad: "Double tap to purchase", "Tap to delete", "Swipe left to remove"
- Good: "Purchases this item", "Deletes the message", "Removes from list"

Run `a11y-check --list-rules` for full descriptions and severities.

## Troubleshooting

### "a11y-check: command not found" in Xcode

Xcode build scripts use a minimal PATH that doesn't include `/opt/homebrew/bin`. Use the **full path** to the binary in your Run Script build phase. See [Xcode integration](#xcode-integration).

### No warnings appear in Xcode after building

| Check | Fix |
|-------|-----|
| **Old binary** — does `a11y-check --help` show `--format xcode`? | [Update the binary](#keeping-the-binary-up-to-date). Homebrew installs can be outdated. |
| **"Based on dependency analysis" is checked** | Uncheck it in the build phase settings so Xcode runs the script every build. |
| **Wrong source path** | `${SRCROOT}` is the folder containing `.xcodeproj`. Print it with `echo "${SRCROOT}" > /tmp/srcroot.txt` in the script to verify. |
| **Binary not at expected path** | Run `which a11y-check` in Terminal and make sure the path in the script matches. |

**Debug tip:** Temporarily change your build phase script to write output to a file so you can inspect it:

```bash
echo "SRCROOT=${SRCROOT}" > /tmp/a11y-check-debug.log
/opt/homebrew/bin/a11y-check "${SRCROOT}/YourAppName" --format xcode >> /tmp/a11y-check-debug.log 2>&1
echo "EXIT CODE: $?" >> /tmp/a11y-check-debug.log
```

After building, open `/tmp/a11y-check-debug.log` to see what happened.

### Build is slow after adding a11y-check

Scanning a large project can take 30–60+ seconds. Scope the scan to a specific subdirectory or file instead of the project root. See [Performance: scope the scan](#performance-scope-the-scan).

### `cannot find type 'SendableMetatype' in scope` during Homebrew install

Run the install with SDKROOT cleared:

```bash
env -u SDKROOT brew install cvs-health/ios-swiftui-accessibility-techniques/a11y-check
```

## License

Apache License 2.0 — see the [repository root LICENSE](../LICENSE).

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
