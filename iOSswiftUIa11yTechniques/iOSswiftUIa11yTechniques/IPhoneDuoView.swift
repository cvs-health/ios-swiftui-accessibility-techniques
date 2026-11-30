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

import SwiftUI

private enum DuoExample: String, Identifiable {
    case nativeTabBar
    case customTabBar
    case nativeToolbar
    case customToolbar
    case customViewToolbarItems

    var id: String { rawValue }
}

struct IPhoneDuoView: View {
    @State private var presented: DuoExample?

    private var darkGreen = Color(red: 0 / 255, green: 102 / 255, blue: 0 / 255)
    private var darkRed = Color(red: 220 / 255, green: 20 / 255, blue: 60 / 255)
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        ScrollView {
            VStack {
                Text("On iPhone Duo, when the device is closed or held in landscape, the system moves the tab bar, toolbar, and navigation bar into a column along the side of the display, so the content keeps the full height of the screen. It only does this for native bars: `TabView`, and `.toolbar` on a `NavigationStack`. A tab bar or toolbar you build yourself from an `HStack` stays horizontal in every pose, takes height from the content on the short outer display, and has nowhere to go when its items no longer fit. Open each example on the iPhone Duo simulator and change poses in Device Hub.")
                    .padding(.bottom)

                exampleHeading("Good Example: native TabView", isGood: true)
                Button("Open Native Tab Bar Example") { presented = .nativeTabBar }
                    .buttonStyle(.bordered)
                DisclosureGroup("Details") {
                    Text("The good example is a native `TabView` with four tabs, each a `NavigationStack` with a `.tabItem` `Label`. Measured on the iPhone Duo simulator running iOS 27.2: on the outer display, and on the inner display in landscape, the tab bar is drawn as a column of tabs on the side of the display, under the Close button, and the list keeps the full height of the screen. At the largest accessibility text size the column stays the same size, so the content still gets the whole height. On the inner display in portrait, it is a standard bottom tab bar. Every tab keeps its name and its selected state in every pose, so the accessibility tree names them Home, Messages, Search, and Profile and marks the selected one, whether the bar is at the bottom or on the side. No code is needed for any of this.")
                }.padding(.bottom).accessibilityHint("Good Example: native TabView")

                exampleHeading("Bad Example: custom tab bar", isGood: false)
                Button("Open Custom Tab Bar Example") { presented = .customTabBar }
                    .buttonStyle(.bordered)
                DisclosureGroup("Details") {
                    Text("The bad example builds its own tab bar from an `HStack` of buttons pinned with `.safeAreaInset(edge: .bottom)`. It has the `.isTabBar` and `.isSelected` traits and a label, so its accessibility tree is correct and it passes a11y-check. On iPhone Duo the system does not know it is a tab bar, so it stays at the bottom in every pose. Measured on the outer display at the Extra Extra Large text size: it shows 9 list rows where the native tab bar shows 11. The bar is 100 of the display's 678 points tall. At the largest accessibility text size it grows to 261 points, more than a third of the screen, the tab names break in the middle of words (Mes-sage-s, Sear-ch), and only about 3 rows of the list are left, against about 6 with the native tab bar. It is also not where native tab bars are on this device, so people who have learned the side column have to look for it.")
                }.padding(.bottom).accessibilityHint("Bad Example: custom tab bar")

                exampleHeading("Good Example: native toolbar", isGood: true)
                Button("Open Native Toolbar Example") { presented = .nativeToolbar }
                    .buttonStyle(.bordered)
                DisclosureGroup("Details") {
                    Text("The good example puts its actions in `.toolbar` on a `NavigationStack`: Close as a `.cancellationAction`, and Share, Favorite, Comment, Print, Duplicate, and Delete in a `.bottomBar` `ToolbarItemGroup`, each a `Label` with a title and a symbol. Measured on the outer display: the system puts Close at the top of the side column and the six actions below it, and the article gets the full height of the screen. At the largest accessibility text size all six actions stay in the column at the same 38 by 38 point size, and the article still gets the full height. When there are more items than fit, the system moves the extras into its overflow menu, which uses each item's title, so give every item both a title and a symbol. On the inner display in portrait the same items are a standard bottom toolbar.")
                }.padding(.bottom).accessibilityHint("Good Example: native toolbar")

                exampleHeading("Bad Example: custom toolbar", isGood: false)
                Button("Open Custom Toolbar Example") { presented = .customToolbar }
                    .buttonStyle(.bordered)
                DisclosureGroup("Details") {
                    Text("The bad example builds its own top bar and bottom toolbar from `HStack`s of icon buttons with `.accessibilityLabel`s. On iPhone Duo both bars stay horizontal in every pose, so on the short outer display the article loses the height of two bars, 138 of the display's 678 points at the Extra Extra Large text size, and Close stays at the top left instead of the top of the side column, where native bars put it. Measured at the largest accessibility text size on the outer display: the six icons no longer fit in the row, there is no overflow menu for them to move into, and the Share button is pushed 13 points past the leading edge of the screen, so part of it is cut off. The two bars have grown to 173 points by then. In landscape on the outer display, they leave room for only about two lines of the article.")
                }.padding(.bottom).accessibilityHint("Bad Example: custom toolbar")

                exampleHeading("Bad Example: native toolbar with custom view items", isGood: false)
                Button("Open Custom View Toolbar Items Example") { presented = .customViewToolbarItems }
                    .buttonStyle(.bordered)
                DisclosureGroup("Details") {
                    Text("This bad example uses a native `.toolbar` on a `NavigationStack`, but each of its six actions is a `Button` whose label is a custom view: a `VStack` of an `Image` and a caption `Text`, a common icon-over-caption pattern. Apple notes that an item with a custom view instead of a title or icon is not placed in the side column. Measured on the iPhone Duo outer display: Close moves to the top of the side column as usual, but the actions stay in a horizontal bar along the bottom of the screen, over the end of the article. Only four of them fit, Share, Favorite, Comment, and Print. The system moves Duplicate and Delete into a More overflow button, and puts that button in the side column, so the same group of actions is split between the bottom bar and the side of the screen, and two of them are hidden behind a button far from the other four. The accessibility tree is correct: each button is named by its caption, the More menu lists Duplicate and Delete by name, and a long press shows the Large Content Viewer, so nothing here is found by a VoiceOver or a11y-check pass. The fix is the good native toolbar example: give each item a `Label` with a title and a symbol and let the system choose how to draw it.")
                }.accessibilityHint("Bad Example: native toolbar with custom view items")
            }
            .navigationTitle("iPhone Duo")
            .padding()
        }
        .fullScreenCover(item: $presented) { example in
            switch example {
            case .nativeTabBar: DuoNativeTabBarExample()
            case .customTabBar: DuoCustomTabBarExample()
            case .nativeToolbar: DuoNativeToolbarExample()
            case .customToolbar: DuoCustomToolbarExample()
            case .customViewToolbarItems: DuoCustomViewToolbarItemsExample()
            }
        }
    }

    @ViewBuilder
    private func exampleHeading(_ title: String, isGood: Bool) -> some View {
        let lightColor = isGood ? darkGreen : darkRed
        let darkColor = isGood ? Color(.systemGreen) : Color(.systemRed)
        Text(title)
            .font(.subheadline)
            .fontWeight(.bold)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
            .foregroundColor(colorScheme == .dark ? darkColor : lightColor)
        Divider()
            .frame(height: 2.0, alignment: .leading)
            .background(colorScheme == .dark ? darkColor : lightColor)
            .padding(.bottom)
    }
}

// MARK: - Shared demo content

private struct DuoTab: Identifiable, Hashable {
    let title: String
    let systemImage: String
    var id: String { title }
}

private let duoTabs = [
    DuoTab(title: "Home", systemImage: "house"),
    DuoTab(title: "Messages", systemImage: "envelope"),
    DuoTab(title: "Search", systemImage: "magnifyingglass"),
    DuoTab(title: "Profile", systemImage: "person.crop.circle")
]

private struct DuoAction: Identifiable {
    let title: String
    let systemImage: String
    var id: String { title }
}

private let duoActions = [
    DuoAction(title: "Share", systemImage: "square.and.arrow.up"),
    DuoAction(title: "Favorite", systemImage: "heart"),
    DuoAction(title: "Comment", systemImage: "bubble.left"),
    DuoAction(title: "Print", systemImage: "printer"),
    DuoAction(title: "Duplicate", systemImage: "plus.square.on.square"),
    DuoAction(title: "Delete", systemImage: "trash")
]

private struct DuoTabContent: View {
    let tab: DuoTab

    var body: some View {
        List {
            ForEach(1...12, id: \.self) { row in
                Text("\(tab.title) item \(row)")
            }
        }
        .navigationTitle(tab.title)
    }
}

private struct DuoArticle: View {
    let status: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Exploring the Coastline")
                    .font(.title)
                    .fontWeight(.bold)
                    .accessibilityAddTraits(.isHeader)
                if !status.isEmpty {
                    Text(status)
                        .foregroundStyle(.secondary)
                }
                Text("The quiet rhythm of the tide has a way of slowing everything down. Morning light spreads across the water, and gulls trace wide circles above the harbor. People gather at the pier for coffee, exchanging small bits of news before the day begins.")
                Text("Just beyond the cliffs, trails weave through pine and cedar. It's the kind of place where you lose track of time, noticing only the wind, the salt in the air, and the sound of waves breaking far below.")
                Text("By evening the harbor lights come on one at a time, and the fishing boats return in a slow line past the breakwater.")
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Article")
    }
}

// MARK: - Good: native TabView

private struct DuoNativeTabBarExample: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selection = "Home"

    var body: some View {
        TabView(selection: $selection) {
            ForEach(duoTabs) { tab in
                NavigationStack {
                    DuoTabContent(tab: tab)
                        .navigationTitle(tab.title)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Close", systemImage: "xmark") { dismiss() }
                                    .accessibilityLabel("Close Native Tab Bar Example")
                            }
                        }
                }
                .tabItem { Label(tab.title, systemImage: tab.systemImage) }
                .tag(tab.title)
            }
        }
    }
}

// MARK: - Bad: custom tab bar

private struct DuoCustomTabBarExample: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selection = "Home"

    var body: some View {
        NavigationStack {
            DuoTabContent(tab: duoTabs.first { $0.title == selection } ?? duoTabs[0])
                .navigationTitle(selection)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                            .accessibilityLabel("Close Custom Tab Bar Example")
                    }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    HStack(spacing: 0) {
                        ForEach(duoTabs) { tab in
                            Button {
                                selection = tab.title
                            } label: {
                                VStack(spacing: 2) {
                                    Image(systemName: tab.systemImage)
                                        .font(.title3)
                                        .accessibilityHidden(true)
                                    Text(tab.title)
                                        .font(.caption)
                                }
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(selection == tab.title ? Color.accentColor : Color.primary)
                            }
                            .accessibilityAddTraits(selection == tab.title ? [.isSelected] : [])
                        }
                    }
                    .padding(.vertical, 8)
                    .background(.bar)
                    .accessibilityElement(children: .contain)
                    .accessibilityAddTraits(.isTabBar)
                    .accessibilityLabel("Navigation")
                }
        }
    }
}

// MARK: - Good: native toolbar

private struct DuoNativeToolbarExample: View {
    @Environment(\.dismiss) private var dismiss
    @State private var status = ""

    var body: some View {
        NavigationStack {
            DuoArticle(status: status)
                .navigationTitle("Article")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                            .accessibilityLabel("Close Native Toolbar Example")
                    }
                    ToolbarItemGroup(placement: .bottomBar) {
                        ForEach(duoActions) { action in
                            Button {
                                status = "\(action.title) selected"
                            } label: {
                                Label(action.title, systemImage: action.systemImage)
                            }
                        }
                    }
                }
        }
    }
}

// MARK: - Bad: custom toolbar

private struct DuoCustomToolbarExample: View {
    @Environment(\.dismiss) private var dismiss
    @State private var status = ""

    var body: some View {
        NavigationStack {
        DuoArticle(status: status)
            .navigationTitle("Article")
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Close Custom Toolbar Example")
                    Spacer()
                    Text("Article")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal)
                .background(.bar)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(duoActions) { action in
                        Button {
                            status = "\(action.title) selected"
                        } label: {
                            Image(systemName: action.systemImage)
                                .font(.title3)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .accessibilityLabel(action.title)
                    }
                }
                .padding(.vertical, 8)
                .background(.bar)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

// MARK: - Bad: native toolbar with custom view items

private struct DuoCustomViewToolbarItemsExample: View {
    @Environment(\.dismiss) private var dismiss
    @State private var status = ""

    var body: some View {
        NavigationStack {
            DuoArticle(status: status)
                .navigationTitle("Article")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                            .accessibilityLabel("Close Custom View Toolbar Items Example")
                    }
                    ToolbarItemGroup(placement: .bottomBar) {
                        ForEach(duoActions) { action in
                            Button {
                                status = "\(action.title) selected"
                            } label: {
                                VStack(spacing: 2) {
                                    Image(systemName: action.systemImage)
                                        .accessibilityHidden(true)
                                    Text(action.title)
                                        .font(.caption2)
                                }
                            }
                            .accessibilityLabel(action.title)
                        }
                    }
                }
        }
    }
}

#Preview {
    NavigationStack {
        IPhoneDuoView()
    }
}
