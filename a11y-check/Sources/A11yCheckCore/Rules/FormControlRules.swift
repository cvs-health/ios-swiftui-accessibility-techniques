/*
   Copyright 2026 CVS Health and/or one of its affiliates

   Licensed under the Apache License, Version 2.0 (the "License");
   you may not use this file except in compliance with the License.
   You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

   Unless required by applicable law or agreed to in writing, software
   distributed under the License is distributed on an "AS IS" BASIS,
   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
   See the License for the specific language governing permissions and
   limitations under the License.
 */

import SwiftSyntax

// MARK: - TextField Missing Label Rule

/// Flags `TextField("", text:)` with an empty placeholder or
/// TextFields that rely only on placeholder text as the accessible name.
///
/// A placeholder is not a label, and not merely because it is invisible once typed into:
/// **VoiceOver stops speaking it too.** Verified on device — enter a value and the placeholder
/// is never announced again, so a populated field reports only its value. "120, text field"
/// does not say whether it is systolic or diastolic.
///
/// That is why this stays `critical` for both variants rather than treating placeholder-only as
/// the milder case. It is arguably the nastier of the two: an empty title fails loudly the first
/// time anyone swipes through the screen, whereas a placeholder-only field **passes** a VoiceOver
/// pass over an empty form and only fails after data entry — which is not how most manual
/// checks are run. These survive audits for that reason.
///
/// Measured at ~82% actionable (9 of 11) on the flagship app.
///
/// The known false-positive mode, left in deliberately: a wrapper component that builds its
/// field in a separate computed property and applies the label to the composed view —
///
/// ```swift
/// var body: some View { textField.anatomyStyle().accessibilityLabel(label) }
/// private var textField: some View { TextField(placeholderText, text: $viewModel.text) }
/// ```
///
/// The field's own chain is bare, so it reports. Crediting it needs the label to be applied to
/// a chain that references *that property*, and nothing looser works: the obvious proxies —
/// an `.accessibilityLabel` anywhere in the file, or anywhere in the same type — both silence
/// three genuine findings in one screen whose labels sit on unrelated favourite buttons. Since
/// a false negative here means a genuinely unnamed text input ships, 2 findings is not worth
/// the risk of a loose check. Suppress them inline instead.
///
/// WCAG 3.3.2 Labels or Instructions — visible label must persist
/// WCAG 4.1.2 Name, Role, Value — accessible name must be provided
/// Reference: TextFieldsView.swift — bad examples have empty or missing labels
public struct TextFieldMissingLabelRule: A11yRule {
    public let id = "textfield-missing-label"
    public let name = "TextField Missing Label"
    public let severity = A11ySeverity.error
    public let impact = A11yImpact.critical
    public let wcagCriteria = ["3.3.2", "4.1.2"]
    public let description = "TextFields must have a persistent visible label (3.3.2) and an accessible name via .accessibilityLabel() (4.1.2). Placeholder text alone is insufficient."

    public init() {}

    /// Returns true if `.accessibilityLabel` appears after this view in source (e.g. in a following statement
    /// after `#if` / `#endif`), so we don't flag when the label is split across statements.
    private func hasAccessibilityLabelInFollowingStatements(chainRoot: ExprSyntax, viewStartOffset: Int, syntax: SourceFileSyntax, viewAliases: [String: String]) -> Bool {
        let viewEndOffset = chainRoot.endPosition.utf8Offset
        let allLabels = ModifierCollector.collect(from: syntax).modifiers(named: "accessibilityLabel")
        guard let firstAfter = allLabels.first(where: { $0.callExpr.positionAfterSkippingLeadingTrivia.utf8Offset > viewEndOffset }) else {
            return false
        }
        let labelOffset = firstAfter.callExpr.positionAfterSkippingLeadingTrivia.utf8Offset
        // If another view starts before this label (after our chain), the label likely belongs to that view
        let otherViewsAfter = ViewHierarchyVisitor.analyze(syntax, viewAliases: viewAliases).detectedViews
            .filter { $0.callExpr.positionAfterSkippingLeadingTrivia.utf8Offset > viewEndOffset }
        if let nextViewOffset = otherViewsAfter.map({ $0.callExpr.positionAfterSkippingLeadingTrivia.utf8Offset }).min(),
           labelOffset >= nextViewOffset {
            return false
        }
        return true
    }

    /// Source-text fallback for a modifier chain split by `#if` / `#endif`, where the
    /// AST-based collector cannot see the label.
    ///
    /// Looks for `.accessibilityLabel(` after the view's chain, and treats it as belonging to
    /// this view only if no other view starts first. "Another view" comes from the detected
    /// views, not from a list of type names: an earlier version compared against six hardcoded
    /// constructors, so a labelled view whose type was not on the list — `ProgressView` in the
    /// case that surfaced this — let the scan run past it and claim its label for the field.
    /// The field then looked labelled and went unreported. Reading positions from the AST also
    /// means wrappers mapped in through `view_aliases` are counted.
    private func hasAccessibilityLabelInSourceAfterView(
        chainRoot: ExprSyntax,
        context: RuleContext,
        otherViewOffsets: [Int]
    ) -> Bool {
        let viewEndOffset = chainRoot.endPosition.utf8Offset
        let source = context.sourceText
        let utf8 = source.utf8
        guard viewEndOffset < utf8.count else { return false }
        let startIdx = utf8.index(utf8.startIndex, offsetBy: viewEndOffset)
        let windowLen = min(2048, utf8.distance(from: startIdx, to: utf8.endIndex))
        guard windowLen > 0,
              let endIdx = utf8.index(startIdx, offsetBy: windowLen, limitedBy: utf8.endIndex) else { return false }
        let window = String(source[startIdx..<endIdx])
        guard let labelRange = window.range(of: ".accessibilityLabel(") else { return false }
        let labelOffset = viewEndOffset + window.utf8.distance(
            from: window.utf8.startIndex,
            to: labelRange.lowerBound.samePosition(in: window.utf8) ?? window.utf8.startIndex
        )
        if let nextView = otherViewOffsets.filter({ $0 > viewEndOffset }).min(), nextView < labelOffset {
            return false
        }
        return true
    }

    /// Walk up the AST to check if this node is inside a LabeledContent call
    /// with a non-empty string label (e.g. `LabeledContent("First Name") { ... }`).
    private func isInsideLabeledContent(_ node: some SyntaxProtocol) -> Bool {
        var current: Syntax? = Syntax(node)
        while let parent = current?.parent {
            if let funcCall = parent.as(FunctionCallExprSyntax.self),
               let callee = funcCall.calledExpression.as(DeclReferenceExprSyntax.self),
               callee.baseName.text == "LabeledContent" {
                if let firstArg = funcCall.arguments.first,
                   firstArg.label == nil,
                   let str = firstArg.expression.as(StringLiteralExprSyntax.self) {
                    let text = str.segments.compactMap { $0.as(StringSegmentSyntax.self)?.content.text }.joined()
                    if !text.trimmingCharacters(in: .whitespaces).isEmpty {
                        return true
                    }
                }
            }
            current = parent
        }
        return false
    }

    /// Whether a text input gets an accessible name from somewhere other than its own title
    /// argument. Shared with `TextEditorMissingLabelRule`, which has no title argument to fall
    /// back on, so both rules credit exactly the same labelling patterns.
    func isLabelled(
        _ view: ViewHierarchyVisitor.DetectedView,
        syntax: SourceFileSyntax,
        context: RuleContext,
        otherViewOffsets: [Int]
    ) -> Bool {
        // Has explicit .accessibilityLabel in the modifier chain — OK
        if view.modifiers.hasModifier("accessibilityLabel") { return true }

        // Modifier chain may be split by #if / #endif; .accessibilityLabel may appear in a following statement
        let viewStart = view.callExpr.positionAfterSkippingLeadingTrivia.utf8Offset
        if hasAccessibilityLabelInFollowingStatements(chainRoot: view.chainRoot, viewStartOffset: viewStart, syntax: syntax, viewAliases: context.configOptions.viewAliases) {
            return true
        }
        // Fallback: scan source after this view's chain for ".accessibilityLabel(" (handles #if / #endif splitting)
        if hasAccessibilityLabelInSourceAfterView(
            chainRoot: view.chainRoot,
            context: context,
            otherViewOffsets: otherViewOffsets
        ) {
            return true
        }

        // Inside LabeledContent("Label") { ... } — the LabeledContent provides
        // both a persistent visible label and the VoiceOver accessible name.
        return isInsideLabeledContent(view.callExpr)
    }

    public func check(syntax: SourceFileSyntax, context: RuleContext) -> [A11yDiagnostic] {
        let visitor = ViewHierarchyVisitor.analyze(syntax, viewAliases: context.configOptions.viewAliases)
        var diagnostics: [A11yDiagnostic] = []

        let textFields = visitor.views(ofType: "TextField") + visitor.views(ofType: "SecureField")
        // Start offsets of every view in the file, so the source-text fallback can tell whether
        // a later `.accessibilityLabel(` belongs to this field or to something in between.
        let otherViewOffsets = visitor.detectedViews.map { $0.callExpr.positionAfterSkippingLeadingTrivia.utf8Offset }

        for view in textFields {
            if isLabelled(view, syntax: syntax, context: context, otherViewOffsets: otherViewOffsets) { continue }

            let inlineLabel = view.firstStringArgument ?? ""
            if inlineLabel.trimmingCharacters(in: .whitespaces).isEmpty {
                diagnostics.append(makeDiagnostic(
                    message: "\(view.viewType) has an empty label and no .accessibilityLabel(). Add a visible Text label (WCAG 3.3.2) and .accessibilityLabel() (WCAG 4.1.2) so VoiceOver users know what to enter.",
                    node: view.callExpr,
                    context: context,
                    wcagCriteriaOverride: ["3.3.2", "4.1.2"],
                    suggestion: "Add a visible Text(\"Label\") above the field and .accessibilityLabel(\"Label\")"
                ))
            } else {
                diagnostics.append(makeDiagnostic(
                    message: "\(view.viewType) uses placeholder text \"\(inlineLabel)\" as its only label. Once a value is entered the placeholder is gone for good: the visible label disappears (WCAG 3.3.2) and VoiceOver stops speaking it, so the field also loses its accessible name (WCAG 4.1.2) — a populated field announces only its value. Note this passes a VoiceOver check on an empty form and fails only after data entry. Add a visible Text label above the field and .accessibilityLabel().",
                    node: view.callExpr,
                    context: context,
                    wcagCriteriaOverride: ["3.3.2", "4.1.2"],
                    suggestion: "Add a visible Text(\"\(inlineLabel)\") label above the field and .accessibilityLabel(\"\(inlineLabel)\")"
                ))
            }
        }
        return diagnostics
    }
}

// MARK: - TextEditor Missing Label Rule

/// Flags a `TextEditor` with no accessible name.
///
/// `TextEditor` has no title or placeholder parameter, so unlike `TextField` it never has a
/// name of its own: a bare `TextEditor(text:)` is announced only as "text view" plus whatever
/// has been typed. A `Text` above it, or one overlaid in a `ZStack` as a fake placeholder, is a
/// separate element and does not name it. It is credited exactly as `textfield-missing-label`
/// credits a field — `.accessibilityLabel` on the editor or a following statement, or an
/// enclosing `LabeledContent("…")`.
///
/// A separate rule ID rather than more types on `textfield-missing-label`, so that a codebase
/// already gating on the TextField rule can tune this one with `severity_overrides` on its own.
/// Measured on its first run: 9 findings across flagship and aetnahealth, 5 real, with the same
/// known false-positive mode as the TextField rule — a wrapper whose editor sits in a computed
/// property and whose label is applied at the call site — plus 2 in example-app-only code.
///
/// WCAG 3.3.2 Labels or Instructions — visible label must persist
/// WCAG 4.1.2 Name, Role, Value — accessible name must be provided
public struct TextEditorMissingLabelRule: A11yRule {
    public let id = "texteditor-missing-label"
    public let name = "TextEditor Missing Label"
    public let severity = A11ySeverity.error
    public let impact = A11yImpact.critical
    public let wcagCriteria = ["3.3.2", "4.1.2"]
    public let description = "TextEditor has no built-in label, so it needs a persistent visible label (3.3.2) and an accessible name via .accessibilityLabel() (4.1.2)."

    private let labelling = TextFieldMissingLabelRule()

    public init() {}

    public func check(syntax: SourceFileSyntax, context: RuleContext) -> [A11yDiagnostic] {
        let visitor = ViewHierarchyVisitor.analyze(syntax, viewAliases: context.configOptions.viewAliases)
        let otherViewOffsets = visitor.detectedViews.map { $0.callExpr.positionAfterSkippingLeadingTrivia.utf8Offset }

        return visitor.views(ofType: "TextEditor").compactMap { view in
            if labelling.isLabelled(view, syntax: syntax, context: context, otherViewOffsets: otherViewOffsets) { return nil }
            return makeDiagnostic(
                message: "TextEditor has no built-in label and no .accessibilityLabel(), so it has no accessible name — VoiceOver announces only \"text view\" and its contents (WCAG 4.1.2). A Text above it or overlaid as a placeholder does not name it. Add a visible Text label above the editor (WCAG 3.3.2) and .accessibilityLabel().",
                node: view.callExpr,
                context: context,
                wcagCriteriaOverride: ["3.3.2", "4.1.2"],
                suggestion: "Add a visible Text(\"Label\") above the editor and .accessibilityLabel(\"Label\")"
            )
        }
    }
}

// MARK: - Slider Missing Label Rule

/// Flags `Slider` without a visible label or `.accessibilityLabel()`.
///
/// WCAG 3.3.2 Labels or Instructions — visible label must persist
/// WCAG 4.1.2 Name, Role, Value — accessible name must be provided
/// Reference: SlidersView.swift — bad example has Slider without label
public struct SliderMissingLabelRule: A11yRule {
    public let id = "slider-missing-label"
    public let name = "Slider Missing Label"
    public let severity = A11ySeverity.error
    public let impact = A11yImpact.critical
    public let wcagCriteria = ["3.3.2", "4.1.2"]
    public let description = "Sliders must have a persistent visible label (3.3.2) and an accessible name (4.1.2)."

    public init() {}

    private func hasLabelInTrailingClosure(_ callExpr: FunctionCallExprSyntax) -> Bool {
        guard let closure = callExpr.trailingClosure else { return false }
        let text = closure.statements.description
        return text.contains("Text(") || text.contains("Label(")
    }

    public func check(syntax: SourceFileSyntax, context: RuleContext) -> [A11yDiagnostic] {
        let visitor = ViewHierarchyVisitor.analyze(syntax, viewAliases: context.configOptions.viewAliases)
        var diagnostics: [A11yDiagnostic] = []

        for view in visitor.views(ofType: "Slider") {
            let mods = view.modifiers

            if mods.hasModifier("accessibilityLabel") { continue }

            // Slider's label can be a string argument or a trailing closure with Text/Label
            let inlineLabel = view.firstStringArgument ?? ""
            let hasLabelsHidden = mods.hasModifier("labelsHidden")
            let hasClosureLabel = hasLabelInTrailingClosure(view.callExpr)

            if hasClosureLabel && !hasLabelsHidden { continue }

            if inlineLabel.trimmingCharacters(in: .whitespaces).isEmpty && !hasClosureLabel {
                diagnostics.append(makeDiagnostic(
                    message: "Slider has no visible label (WCAG 3.3.2) and no accessible name (WCAG 4.1.2). Add label text and .accessibilityLabel().",
                    node: view.callExpr,
                    context: context,
                    wcagCriteriaOverride: ["3.3.2", "4.1.2"],
                    suggestion: "Add a visible Text(\"Label\") above the Slider and .accessibilityLabel(\"Label\")"
                ))
            } else if hasLabelsHidden {
                diagnostics.append(makeDiagnostic(
                    message: "Slider uses .labelsHidden() without .accessibilityLabel(). The visible label is hidden but VoiceOver still needs an accessible name (WCAG 4.1.2).",
                    node: view.callExpr,
                    context: context,
                    wcagCriteriaOverride: ["4.1.2"],
                    suggestion: "Add .accessibilityLabel(\"description\") when using .labelsHidden()"
                ))
            }
        }
        return diagnostics
    }
}

// MARK: - Stepper Missing Label Rule

/// Flags `Stepper` without a visible label or `.accessibilityLabel()`.
///
/// WCAG 3.3.2 Labels or Instructions — visible label must persist
/// WCAG 4.1.2 Name, Role, Value — accessible name must be provided
/// Reference: SteppersView.swift
public struct StepperMissingLabelRule: A11yRule {
    public let id = "stepper-missing-label"
    public let name = "Stepper Missing Label"
    public let severity = A11ySeverity.error
    public let impact = A11yImpact.critical
    public let wcagCriteria = ["3.3.2", "4.1.2"]
    public let description = "Steppers must have a persistent visible label (3.3.2) and an accessible name (4.1.2)."

    public init() {}

    public func check(syntax: SourceFileSyntax, context: RuleContext) -> [A11yDiagnostic] {
        let visitor = ViewHierarchyVisitor.analyze(syntax, viewAliases: context.configOptions.viewAliases)
        var diagnostics: [A11yDiagnostic] = []

        for view in visitor.views(ofType: "Stepper") {
            let mods = view.modifiers
            if mods.hasModifier("accessibilityLabel") { continue }

            let inlineLabel = view.firstStringArgument ?? ""
            if inlineLabel.trimmingCharacters(in: .whitespaces).isEmpty {
                if let closure = view.callExpr.trailingClosure {
                    let text = closure.statements.description
                    if text.contains("Text(") || text.contains("Label(") { continue }
                }
                diagnostics.append(makeDiagnostic(
                    message: "Stepper has no visible label (WCAG 3.3.2) and no accessible name (WCAG 4.1.2). Add label text and .accessibilityLabel().",
                    node: view.callExpr,
                    context: context,
                    wcagCriteriaOverride: ["3.3.2", "4.1.2"],
                    suggestion: "Add a visible Text(\"Label\") above the Stepper and .accessibilityLabel(\"Label\")"
                ))
            }
        }
        return diagnostics
    }
}

// MARK: - Picker Missing Label Rule

/// Flags `Picker` without a visible label or `.accessibilityLabel()`.
///
/// WCAG 3.3.2 Labels or Instructions — visible label must persist
/// WCAG 4.1.2 Name, Role, Value — accessible name must be provided
/// Reference: PickersView.swift
public struct PickerMissingLabelRule: A11yRule {
    public let id = "picker-missing-label"
    public let name = "Picker Missing Label"
    public let severity = A11ySeverity.error
    public let impact = A11yImpact.critical
    public let wcagCriteria = ["3.3.2", "4.1.2"]
    public let description = "Pickers must have a persistent visible label (3.3.2) and an accessible name (4.1.2)."

    public init() {}

    public func check(syntax: SourceFileSyntax, context: RuleContext) -> [A11yDiagnostic] {
        let visitor = ViewHierarchyVisitor.analyze(syntax, viewAliases: context.configOptions.viewAliases)
        var diagnostics: [A11yDiagnostic] = []

        for view in visitor.views(ofType: "Picker") {
            let mods = view.modifiers
            if mods.hasModifier("accessibilityLabel") { continue }

            // The first positional argument is the visible label, literal or not —
            // `Picker(viewModel.title, selection:)` is labelled.
            if view.hasNonEmptyLeadingLabelArgument { continue }

            // `Picker(selection:content:label:)` puts the label in a view builder instead.
            if view.hasNonEmptyLabelClosure { continue }

            // A Picker that *is* a menu's content is named by the menu, not by itself.
            if Self.isMenuContent(view.callExpr) { continue }

            let inlineLabel = view.firstStringArgument ?? ""
            if inlineLabel.trimmingCharacters(in: .whitespaces).isEmpty {
                diagnostics.append(makeDiagnostic(
                    message: "Picker has no visible label (WCAG 3.3.2) and no accessible name (WCAG 4.1.2). Add label text and .accessibilityLabel().",
                    node: view.callExpr,
                    context: context,
                    wcagCriteriaOverride: ["3.3.2", "4.1.2"],
                    suggestion: "Add a visible Text(\"Label\") above the Picker and .accessibilityLabel(\"Label\")"
                ))
            }
        }
        return diagnostics
    }

    /// Whether this Picker is the content of a `Menu`, as opposed to a control on a screen.
    ///
    /// `Menu { Picker("", selection:).pickerStyle(.inline) } label: { … }` is how a design
    /// system builds a dropdown: the menu's own label names the control and the picker supplies
    /// the options. The picker's empty label is never rendered or announced, so asking for one
    /// reports a correctly-named dropdown as nameless. Five of sixteen findings on the flagship
    /// app were this shape.
    ///
    /// The *label* closure of a menu is a different thing and is not matched here — a picker
    /// written there really would be the menu's visible name.
    static func isMenuContent(_ node: FunctionCallExprSyntax) -> Bool {
        var cursor: Syntax? = Syntax(node).parent
        while let current = cursor {
            if let closure = current.as(ClosureExprSyntax.self) {
                // A trailing `label:` closure is a labelled argument; the content closure is
                // the unlabelled one attached directly to the call.
                if let call = closure.parent?.as(FunctionCallExprSyntax.self),
                   call.trailingClosure?.id == closure.id,
                   call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "Menu" {
                    return true
                }
            }
            // Do not escape the enclosing view's body looking for a menu further out.
            if current.is(VariableDeclSyntax.self) || current.is(FunctionDeclSyntax.self) {
                return false
            }
            cursor = current.parent
        }
        return false
    }
}

// MARK: - Picker Style Accessibility Rule

/// Flags `Picker` views using `WheelPickerStyle` or `SegmentedPickerStyle` that are
/// missing `.accessibilityLabel` or `.accessibilityElement(children: .contain)`.
///
/// WCAG 4.1.2 Name, Role, Value — these picker styles require both modifiers
/// for VoiceOver to speak the accessible label.
public struct PickerStyleAccessibilityRule: A11yRule {
    public let id = "picker-style-missing-accessibility"
    public let name = "Picker Style Missing Accessibility Modifiers"
    public let severity = A11ySeverity.error
    public let impact = A11yImpact.critical
    public let wcagCriteria = ["4.1.2"]
    public let description = "Pickers using WheelPickerStyle or SegmentedPickerStyle must have .accessibilityLabel and .accessibilityElement(children: .contain) or VoiceOver will not speak the label."

    public init() {}

    private func isWheelOrSegmentedStyle(_ mods: ModifierCollector) -> Bool {
        mods.modifiers(named: "pickerStyle").contains { mod in
            guard let text = mod.arguments.first?.text else { return false }
            return text.contains("wheel") || text.contains("Wheel")
                || text.contains("segmented") || text.contains("Segmented")
        }
    }

    private func hasAccessibilityElementContain(_ mods: ModifierCollector) -> Bool {
        mods.modifiers(named: "accessibilityElement").contains { mod in
            mod.arguments.contains { $0.label == "children" && $0.text.contains("contain") }
        }
    }

    public func check(syntax: SourceFileSyntax, context: RuleContext) -> [A11yDiagnostic] {
        let visitor = ViewHierarchyVisitor.analyze(syntax, viewAliases: context.configOptions.viewAliases)
        var diagnostics: [A11yDiagnostic] = []

        for view in visitor.views(ofType: "Picker") {
            let mods = view.modifiers

            guard isWheelOrSegmentedStyle(mods) else { continue }

            // One defect, one finding. A picker with no visible label at all is
            // `picker-missing-label`'s to report, and it says the more useful thing: add a
            // label. Reporting both put two critical errors on the same line for the same
            // `Picker("", selection:)` — every one of this rule's eight findings on the
            // flagship app was a duplicate of that rule's, with none of its own.
            //
            // What remains is this rule's actual subject: a picker that *has* a visible label
            // which the wheel or segmented style then suppresses.
            if !view.hasNonEmptyLeadingLabelArgument,
               (view.firstStringArgument ?? "").trimmingCharacters(in: .whitespaces).isEmpty,
               !mods.hasModifier("accessibilityLabel") {
                continue
            }

            let hasLabel = mods.hasModifier("accessibilityLabel")
            let hasContain = hasAccessibilityElementContain(mods)

            if hasLabel && hasContain { continue }

            let styleName = mods.modifiers(named: "pickerStyle").first
                .flatMap { $0.arguments.first?.text } ?? "wheel/segmented"

            if !hasLabel && !hasContain {
                let fix = makeModifierFix(
                    chainRoot: view.chainRoot,
                    modifier: ".accessibilityElement(children: .contain)",
                    sourceFile: syntax
                )
                diagnostics.append(makeDiagnostic(
                    message: "Picker with \(styleName) style is missing both .accessibilityLabel() and .accessibilityElement(children: .contain). Without these modifiers, VoiceOver will not speak the picker's label.",
                    node: view.callExpr,
                    context: context,
                    fix: fix,
                    suggestion: "Add .accessibilityLabel(\"Label\") and .accessibilityElement(children: .contain)"
                ))
            } else if !hasLabel {
                let fix = makeModifierFix(
                    chainRoot: view.chainRoot,
                    modifier: ".accessibilityLabel(\"Label\")",
                    sourceFile: syntax
                )
                diagnostics.append(makeDiagnostic(
                    message: "Picker with \(styleName) style is missing .accessibilityLabel(). Add .accessibilityLabel() matching the visible label text so VoiceOver can identify this picker.",
                    node: view.callExpr,
                    context: context,
                    fix: fix,
                    suggestion: "Add .accessibilityLabel(\"Label\") matching the visible label"
                ))
            } else {
                let fix = makeModifierFix(
                    chainRoot: view.chainRoot,
                    modifier: ".accessibilityElement(children: .contain)",
                    sourceFile: syntax
                )
                diagnostics.append(makeDiagnostic(
                    message: "Picker with \(styleName) style is missing .accessibilityElement(children: .contain). Without this modifier, VoiceOver will not speak the .accessibilityLabel.",
                    node: view.callExpr,
                    context: context,
                    fix: fix,
                    suggestion: "Add .accessibilityElement(children: .contain)"
                ))
            }
        }
        return diagnostics
    }
}
