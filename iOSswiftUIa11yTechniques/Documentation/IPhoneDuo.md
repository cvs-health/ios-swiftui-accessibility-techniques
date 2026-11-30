# iPhone Duo
iPhone Duo is a foldable iPhone with a compact outer display and a larger inner display. When the device is closed, and on the inner display in landscape, the system moves the tab bar, toolbar, and navigation bar into a column along the side of the display so the content keeps the full height of the screen. On the inner display in portrait the bars stay at the top and bottom. **The system only does this for native bars.** Use `TabView` and `.toolbar` on a `NavigationStack`. A tab bar or toolbar built from an `HStack` stays horizontal in every pose. It takes height from the content on the short outer display, gets bigger with the text size, and has nowhere to go when its items no longer fit.

- **Use `TabView` for tabs.** A native `TabView` becomes a column of tabs on the side of the outer display and stays the same size at every text size. Each tab keeps its name and selected state in the accessibility tree in every pose. No code is needed.
- **Don't build a tab bar from an `HStack`.** It can have the right traits (`.isTabBar`, `.isSelected`, and `.accessibilityElement(children: .contain)`) and still be wrong on iPhone Duo, because the system doesn't know it is a tab bar. Measured on the outer display: a custom tab bar pinned with `.safeAreaInset(edge: .bottom)` is 100 of the display's 678 points tall. At the largest accessibility text size it grows to 261 points, the tab names break in the middle of words, and about 3 rows of a list are visible against about 6 with `TabView`.
- **Use `.toolbar` for toolbars.** Put Close or Back in a `.cancellationAction` and actions in `ToolbarItemGroup(placement: .bottomBar)`. On the outer display the system puts Close at the top of the side column and the actions below it. Measured with six actions at the largest accessibility text size: all six stay in the column at 38 by 38 points, and the content keeps the full height.
- **Give every toolbar item a title and a symbol.** Use `Label("Share", systemImage: "square.and.arrow.up")`. A side column shows the symbol, and the system overflow menu that holds items that don't fit shows the title. Apple notes that an item with only a title, or with a custom view, is not placed in the side column.
- **Don't give toolbar items a custom view as their label**, even inside a native `.toolbar`. A `Button` whose label is a `VStack` of an `Image` and a caption `Text` is not placed in the side column. Measured on the outer display with six such items: Close moved to the top of the side column, but the actions stayed in a horizontal bar along the bottom of the screen. Only four fit, and the system put Duplicate and Delete behind a More overflow button in the side column, so one group of actions was split across two edges of the screen. The accessibility tree, the More menu, and the Large Content Viewer were all correct, so only looking at the screen finds this.
- **Don't build a toolbar from an `HStack`.** A custom top bar and bottom toolbar stay horizontal, so the content loses the height of both bars, and Close stays in the top-left corner instead of the top of the side column, where native bars put it. A fixed row also has no overflow menu. Measured at the largest accessibility text size on the outer display: six icon buttons no longer fit, and the first one is pushed 13 points past the leading edge of the screen, so part of it is cut off. In landscape on the outer display, the two bars leave room for about two lines of content.
- **Check a custom bar's accessibility tree and its layout.** Both custom bars on this page pass a11y-check, and their accessibility trees are correct: every button has a name, the tab bar has its traits and a label, and the selected tab is marked Selected. The failure is in the layout: lost content height, clipped targets, and controls that aren't where people expect them. To find it, look at the screen in each pose and at large text sizes.
- **Test every pose.** Run the app on the iPhone Duo simulator (Xcode 27.1 or later, iOS 27.1 or later runtime), and use the Closed, Partially Open, Open, and Rotate buttons in Device Hub together with the Text Size slider in its Settings inspector.

## Applicable WCAG Success Criteria
- [1.4.4 Resize Text](https://www.w3.org/WAI/WCAG22/Understanding/resize-text)
- [1.4.10 Reflow](https://www.w3.org/WAI/WCAG22/Understanding/reflow)

At large text sizes the custom toolbar cuts off a control at the edge of the screen and the custom tab bar breaks its labels in the middle of words, which is loss of content and functionality under 1.4.4 and 1.4.10. Most of the cost of a custom bar on iPhone Duo is lost content height and controls that aren't where native apps put them. No success criterion covers that, but Apple's iPhone Duo guidance, linked below, does.

## Apple Developer Documentation
- [Preparing your app for iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo)
- [Human Interface Guidelines: Designing for iPhone Duo](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo)
- [TabView](https://developer.apple.com/documentation/swiftui/tabview)
- [View/toolbar(content:)](https://developer.apple.com/documentation/swiftui/view/toolbar(content:)-5w0tj)
- [ToolbarItemPlacement](https://developer.apple.com/documentation/swiftui/toolbaritemplacement)

## Related Techniques
- [Tabs](Tabs.md)
- [Toolbars](Toolbars.md)
- [Responsive Layouts](ResponsiveLayouts.md)

## Swift Technique Source Code
[IPhoneDuoView.swift](../iOSswiftUIa11yTechniques/IPhoneDuoView.swift)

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
