import Foundation
import SwiftSyntax
import SwiftParser

/// Registry of all accessibility rules. Manages rule registration, configuration,
/// and execution against source files.
public final class RuleRegistry {

    /// All registered rules.
    public private(set) var rules: [any A11yRule] = []

    /// Rule IDs to disable.
    public var disabledRuleIDs: Set<String> = []

    /// Loaded project configuration.
    public var config: A11yConfig = .empty

    /// Asset catalog colors discovered for the project, including dark-mode and high-contrast variants.
    public var assetColors: AssetCatalogParser.ThemedColorMap = [:]
    /// View struct names that receive `.navigationTitle()` from a parent at the call site.
    /// Built by `buildNavigationTitleIndex(at:)` during `analyzeDirectory`.
    public var externallyTitledViews: Set<String> = []
    /// Project modifiers that set a page title internally, e.g. a design-system
    /// `applyNavigationChrome(title:)`. Built by the same pre-pass.
    public var titleSettingModifiers: Set<String> = []
    /// View struct names that set a page title in their own body, so a navigation host
    /// wrapping one is titled at runtime. Built by the same pre-pass.
    public var selfTitledViews: Set<String> = []
    /// Findings dropped by inline directives across the run, and how many of those came from
    /// a directive written for SwiftLint. Reported by the CLI so a run is never silently quieter.
    public private(set) var suppressedByDirective = 0
    public private(set) var suppressedBySwiftLintDirective = 0
    /// Design-system tokens that carry their own accessibility label.
    /// Built by `buildNavigationTitleIndex(at:)` during `analyzeDirectory`.
    public var labelledTokens: Set<String> = []
    /// Localised constant name → English text. Built by `buildIndexes(at:)`.
    public var localizedText: [String: String] = [:]
    /// Constant name → localisation key, accumulated across every indexed directory.
    private var localizationKeys: [String: String] = [:]
    /// Localisation key → English value, accumulated the same way.
    private var stringCatalogue: [String: String] = [:]

    /// Create a registry with all built-in rules.
    public init() {
        registerBuiltInRules()
    }

    /// Register a single rule.
    public func register(_ rule: any A11yRule) {
        rules.append(rule)
    }

    /// Register all built-in rules.
    private func registerBuiltInRules() {
        // Images (WCAG 1.1.1)
        register(ImageMissingLabelRule())
        register(ImageLabelContainsImageRule())

        // Headings (WCAG 1.3.1)
        register(HeadingTraitMissingRule())
        register(FakeHeadingInLabelRule())

        // Buttons (WCAG 4.1.2, 2.4.6)
        register(ButtonLabelContainsRoleRule())
        register(IconOnlyButtonMissingLabelRule())
        register(VisuallyDisabledNotSemanticallyRule())
        register(DuplicateButtonLabelRule())

        // Accessibility Value (WCAG 4.1.2)
        register(ValueContainsRoleRule())

        // Accessibility Label (WCAG 4.1.2)
        register(LabelContainsRoleRule())

        // Traits (WCAG 4.1.2)
        register(TapGestureMissingButtonTraitRule())

        // Toggles (WCAG 4.1.2)
        register(ToggleMissingLabelRule())

        // Links (WCAG 4.1.2, 2.4.4)
        register(ButtonUsedAsLinkRule())
        register(GenericLinkTextRule())

        // Touch Targets (WCAG 2.5.8)
        register(SmallTouchTargetRule())

        // Dynamic Type (WCAG 1.4.4)
        register(FixedFontSizeRule())
        register(LineLimit1Rule())
        register(FixedHeightTextRule())

        // Page Titles (WCAG 2.4.2)
        register(MissingNavigationTitleRule())

        // Accessibility Hidden (WCAG 4.1.2)
        register(HiddenOnParentWithControlsRule())
        register(HiddenLabelTextRule())

        // Dark Mode / Contrast (WCAG 1.4.3)
        register(HardcodedColorRule())
        register(ColorContrastRule())

        // Form Controls (WCAG 4.1.2)
        register(TextFieldMissingLabelRule())
        register(TextEditorMissingLabelRule())
        register(SliderMissingLabelRule())
        register(StepperMissingLabelRule())
        register(PickerMissingLabelRule())
        register(PickerStyleAccessibilityRule())

        // Focus return (WCAG 2.4.3, 2.1.2)
        register(SheetFocusReturnRule())

        // Animation / Motion (WCAG 2.3.1)
        register(ReduceMotionRule())

        // Tab Views (WCAG 4.1.2, 2.4.2)
        register(TabViewMissingLabelRule())

        // Input Purpose (WCAG 1.3.5)
        register(InputPurposeRule())

        // Gesture Alternatives (WCAG 2.1.1, 2.5.1)
        register(CustomGestureMissingAlternativeRule())

        // Reading Order / Grouping (WCAG 1.3.1, 1.3.2, 2.5.1, 2.1.1)
        register(AccessibilityGroupingRule())
        register(ZStackSequenceRule())
        register(SortPriorityOverusedRule())
        register(SortPriorityNegativeRule())
        register(ButtonGroupMissingContainerLabelRule())

        // Timing (WCAG 2.2.1)
        register(TimingAdjustableRule())

        // Label in Name (WCAG 2.5.3)
        register(LabelInNameRule())

        // Orientation (WCAG 1.3.4)
        register(OrientationLockRule())

        // Accessibility Hints (WCAG 3.3.2)
        register(MissingAccessibilityHintRule())
        register(BadHintContentRule())

        // Dragging Movements (WCAG 2.5.7)
        register(DraggableMissingAccessibilityActionRule())

        // Motion Actuation (WCAG 2.5.4)
        register(MotionActuationMissingAlternativeRule())

        // Context Changes on Input (WCAG 3.2.2)
        register(InputTriggersContextChangeRule())

        // Video / Audio Auto-play (WCAG 1.4.2)
        register(VideoAudioAutoplayRule())
    }

    /// Apply a config: merge disabled rules and enabled-only from config with CLI overrides.
    public func applyConfig(_ config: A11yConfig) {
        self.config = config
        disabledRuleIDs.formUnion(config.disabledRules)
    }

    /// Get all enabled rules (excluding disabled ones, respecting enabledOnly allowlist).
    public var enabledRules: [any A11yRule] {
        var filtered = rules.filter { !disabledRuleIDs.contains($0.id) }
        if !config.enabledOnly.isEmpty {
            filtered = filtered.filter { config.enabledOnly.contains($0.id) }
        }
        return filtered
    }

    /// Analyze a single source file and return all diagnostics.
    public func analyze(sourceText: String, filePath: String) -> [A11yDiagnostic] {
        let syntax = Parser.parse(source: sourceText)
        let converter = SourceLocationConverter(fileName: filePath, tree: syntax)
        let context = RuleContext(
            filePath: filePath,
            sourceText: sourceText,
            locationConverter: converter,
            disabledRules: disabledRuleIDs,
            severityOverrides: config.severityOverrides,
            configOptions: config.options,
            assetColors: assetColors,
            externallyTitledViews: externallyTitledViews,
            labelledTokens: labelledTokens,
            localizedText: localizedText,
            titleSettingModifiers: titleSettingModifiers,
            selfTitledViews: selfTitledViews
        )

        var allDiagnostics: [A11yDiagnostic] = []
        for rule in enabledRules {
            let diagnostics = rule.check(syntax: syntax, context: context)
            allDiagnostics.append(contentsOf: diagnostics)
        }

        // Filter out inline suppressions
        let suppression = InlineSuppressionFilter.apply(
            allDiagnostics,
            sourceText: sourceText,
            statementRanges: InlineSuppressionFilter.statementRanges(
                syntax: syntax,
                converter: converter
            )
        )
        allDiagnostics = suppression.kept
        suppressedByDirective += suppression.suppressed
        suppressedBySwiftLintDirective += suppression.suppressedBySwiftLint
        // Preview scaffolding never ships, so a finding there is not actionable.
        allDiagnostics = PreviewCodeFilter.filter(
            allDiagnostics,
            syntax: syntax,
            converter: converter
        )

        // Populate source snippets (1 line before, variable lines after)
        let sourceLines = sourceText.components(separatedBy: "\n")
        for i in allDiagnostics.indices {
            let diagLine = allDiagnostics[i].line // 1-based
            let start = max(0, diagLine - 2)      // 1 line before (0-based)
            // When the flagged line opens a trailing closure, show enough lines
            // after to capture the typical container body (children + closing }).
            let flaggedContent = sourceLines[diagLine - 1].trimmingCharacters(in: .whitespaces)
            let opensContainer = flaggedContent.hasSuffix("{")
                && !flaggedContent.hasSuffix("{}")
                && !flaggedContent.hasSuffix("{ }")
            let afterLines = opensContainer ? 5 : 3
            let end = min(sourceLines.count - 1, diagLine - 1 + afterLines) // N lines after (0-based)
            let snippet = (start...end).map { idx in
                let lineNum = idx + 1
                let marker = (lineNum == diagLine) ? ">" : " "
                return "\(marker) \(lineNum) | \(sourceLines[idx])"
            }.joined(separator: "\n")
            allDiagnostics[i].sourceSnippet = snippet
        }

        // Sort by line, then column
        allDiagnostics.sort { ($0.line, $0.column) < ($1.line, $1.column) }
        return allDiagnostics
    }

    /// Analyze a file at the given path.
    public func analyzeFile(at path: String) throws -> [A11yDiagnostic] {
        let sourceText = try String(contentsOfFile: path, encoding: .utf8)
        return analyze(sourceText: sourceText, filePath: path)
    }

    /// Pre-pass: scan all .swift files to build `externallyTitledViews` — the set of View struct
    /// names that receive `.navigationTitle()` from a parent navigation container at the call site.
    /// Called once by `analyzeDirectory` before per-file analysis begins.
    /// Build the cross-file indexes for a directory, adding to whatever is already known.
    ///
    /// Additive on purpose. A run covering several package directories calls this once per
    /// directory, and the thing being indexed usually lives in a different package from the
    /// code that uses it — a design system's icon catalogue sits in a shared module while the
    /// call sites are spread across feature modules. Overwriting per directory meant the index
    /// was empty for every directory except the one holding the definitions.
    public func buildIndexes(at directoryPath: String) {
        buildNavigationTitleIndex(at: directoryPath)
    }

    private func buildNavigationTitleIndex(at directoryPath: String) {
        let fileManager = FileManager.default
        guard let enumerator = fileManager.enumerator(atPath: directoryPath) else { return }
        var found = Set<String>()
        var labelled = Set<String>()
        var titleModifiers = Set<String>()
        var selfTitled = Set<String>()
        // Only worth indexing tokens when a wrapper has been aliased in — nothing reads the
        // set otherwise, and it costs a parse per matching file.
        let wantsTokenIndex = !config.options.viewAliases.isEmpty
        while let relativePath = enumerator.nextObject() as? String {
            guard relativePath.hasSuffix(".swift") else { continue }
            if config.shouldExclude(relativePath: relativePath) { continue }
            let fullPath = (directoryPath as NSString).appendingPathComponent(relativePath)
            guard let sourceText = try? String(contentsOfFile: fullPath, encoding: .utf8) else { continue }
            if wantsTokenIndex,
               LabelledTokenScanner.labelPropertyNames.contains(where: { sourceText.contains($0) }) {
                labelled.formUnion(LabelledTokenScanner.scan(Parser.parse(source: sourceText)))
            }
            // Localised constants, for rules that judge wording. Cheap pre-filter: the
            // declaration always names a lookup function.
            if sourceText.contains("Localized.") || sourceText.contains("localizedString") {
                let found = StringCatalogIndex.KeyCollector.collect(from: Parser.parse(source: sourceText))
                localizationKeys.merge(found) { existing, _ in existing }
            }
            // Fast pre-filter: the external-title pattern requires a @ViewBuilder function
            // called with .navigationTitle(...) chained at the call site. Only parse files
            // that contain @ViewBuilder — this cuts the pre-pass from O(all files) to O(few).
            // A house modifier that sets the title need not involve @ViewBuilder, so it is
            // scanned on its own pre-filter: the body has to mention a title modifier at all.
            if sourceText.contains("navigationTitle") || sourceText.contains("navigationBarTitle") {
                let parsed = Parser.parse(source: sourceText)
                titleModifiers.formUnion(TitleModifierScanner.scan(parsed))
                selfTitled.formUnion(SelfTitledViewScanner.scan(parsed))
            }
            guard sourceText.contains("@ViewBuilder") else { continue }
            let syntax = Parser.parse(source: sourceText)
            let scanner = NavigationTitleCallSiteScanner(viewMode: .sourceAccurate)
            scanner.walk(syntax)
            found.formUnion(scanner.resolvedExternallyTitledViews())
        }
        externallyTitledViews.formUnion(found)
        labelledTokens.formUnion(labelled)
        titleSettingModifiers.formUnion(titleModifiers)
        selfTitledViews.formUnion(selfTitled)

        // Join the Swift constants to the string catalogues. Done once per directory so a run
        // covering several packages resolves a constant declared in one against a catalogue
        // shipped in another.
        // The constants and the catalogue that defines their keys are usually in different
        // packages, so both sides accumulate across directories and the join is recomputed from
        // the full set each time. The CLI indexes every path before analysing any file, so by
        // the time a rule reads this the join is complete.
        stringCatalogue.merge(StringCatalogIndex.catalogue(at: directoryPath)) { existing, _ in existing }
        if !localizationKeys.isEmpty, !stringCatalogue.isEmpty {
            for (name, key) in localizationKeys {
                if let text = stringCatalogue[key] { localizedText[name] = text }
            }
            // Index the raw keys too, so a key written inline at the call site —
            // `Button(Localized.string("learnMore"))` — resolves through the same map.
            localizedText.merge(stringCatalogue) { existing, _ in existing }
        }
    }

    /// Analyze all .swift files in a directory (recursively).
    public func analyzeDirectory(at path: String) throws -> [A11yDiagnostic] {
        buildNavigationTitleIndex(at: path)
        let fileManager = FileManager.default
        var allDiagnostics: [A11yDiagnostic] = []

        guard let enumerator = fileManager.enumerator(atPath: path) else {
            return []
        }

        while let relativePath = enumerator.nextObject() as? String {
            guard relativePath.hasSuffix(".swift") else { continue }
            if config.shouldExclude(relativePath: relativePath) { continue }
            let fullPath = (path as NSString).appendingPathComponent(relativePath)
            do {
                let diagnostics = try analyzeFile(at: fullPath)
                allDiagnostics.append(contentsOf: diagnostics)
            } catch {
                // Skip files that can't be read
                continue
            }
        }

        allDiagnostics.sort { ($0.filePath, $0.line, $0.column) < ($1.filePath, $1.line, $1.column) }
        return allDiagnostics
    }
}
