import SwiftUI

/// A bar at the bottom of a terminal window. It shows the keyboard shortcuts of
/// common commands, and it lets the user switch between light and dark appearance.
///
/// The user can hide the bar with View > Command Help Bar.
struct CommandHelpBar: View {
    /// We read the appearance from the app delegate, so all windows stay in sync.
    @ObservedObject var appDelegate: AppDelegate

    /// The config gives the keyboard shortcut of each command.
    let config: Ghostty.Config

    /// Called when the user clicks a command. The value is a Ghostty binding action.
    let perform: (String) -> Void

    var body: some View {
        let entries = CommandHelpEntry.entries(config: config)

        HStack(spacing: 8) {
            // Show as many commands as fit in the window, in order of importance.
            ViewThatFits(in: .horizontal) {
                ForEach((0...entries.count).reversed(), id: \.self) { count in
                    HStack(spacing: 12) {
                        ForEach(entries.prefix(count)) { entry in
                            CommandHelpItem(entry: entry) { perform(entry.action) }
                        }
                    }
                    .fixedSize()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            AppearancePicker(selection: appDelegate.appearanceOverride) { appearance in
                appDelegate.setAppearance(appearance)
            }

            Button {
                appDelegate.toggleCommandHelpBar(nil)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusable(false)
            .help("Hide the command help bar. Show it again with View > Command Help Bar.")
            .accessibilityLabel("Hide command help bar")
        }
        .padding(.horizontal, 10)
        .frame(height: 28)
        .frame(maxWidth: .infinity)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

/// One command in the command help bar.
struct CommandHelpEntry: Identifiable, Equatable {
    /// The Ghostty binding action, for example `new_tab`.
    let action: String

    /// The short name that we show next to the shortcut.
    let title: String

    /// The shortcut text, for example `⌘T`.
    let shortcut: String

    var id: String { action }

    /// The commands that we show, in order of importance. When the window is narrow,
    /// we remove commands from the end of this list.
    ///
    /// Do not add commands that are bound with `performable:` (for example
    /// `start_search`). The config does not report a shortcut for them.
    static let commands: [(action: String, title: String)] = [
        ("toggle_command_palette", "All Commands"),
        ("new_tab", "New Tab"),
        ("new_split:right", "Split Right"),
        ("new_split:down", "Split Down"),
        ("goto_split:next", "Next Split"),
        ("toggle_split_zoom", "Zoom Split"),
        ("open_config", "Settings"),
    ]

    /// Return the commands that have a keyboard shortcut in the given config.
    /// A command without a shortcut is not shown.
    @MainActor static func entries(config: Ghostty.Config) -> [CommandHelpEntry] {
        commands.compactMap { command in
            guard let shortcut = config.keyboardShortcut(for: command.action) else { return nil }
            return CommandHelpEntry(action: command.action, title: command.title, shortcut: shortcut.description)
        }
    }
}

private struct CommandHelpItem: View {
    let entry: CommandHelpEntry
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(entry.shortcut)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.primary.opacity(0.08))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(Color.primary.opacity(0.15), lineWidth: 0.5)
                    )

                Text(entry.title)
                    .font(.system(size: 11))
                    .foregroundStyle(isHovered ? .primary : .secondary)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.primary.opacity(isHovered ? 0.08 : 0))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .help("\(entry.title) (\(entry.shortcut))")
        .accessibilityLabel("\(entry.title), shortcut \(entry.shortcut)")
    }
}

/// Three buttons: Auto, Light and Dark.
private struct AppearancePicker: View {
    /// The current appearance override. Nil means that we use the configuration.
    let selection: AppDelegate.Appearance?

    /// Called with the new appearance. Nil means "Auto".
    let select: (AppDelegate.Appearance?) -> Void

    private struct Option: Identifiable {
        let appearance: AppDelegate.Appearance?
        let title: String
        let symbol: String

        var id: String { title }
    }

    private let options: [Option] = [
        .init(appearance: nil, title: "Auto", symbol: "circle.lefthalf.filled"),
        .init(appearance: .light, title: "Light", symbol: "sun.max.fill"),
        .init(appearance: .dark, title: "Dark", symbol: "moon.fill"),
    ]

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options) { option in
                let selected = isSelected(option.appearance)
                Button {
                    select(option.appearance)
                } label: {
                    Image(systemName: option.symbol)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(selected ? .primary : .secondary)
                        .frame(width: 22, height: 18)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.primary.opacity(selected ? 0.14 : 0))
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .focusable(false)
                .help(option.appearance == nil
                      ? "Auto: follow the configuration and the system appearance"
                      : "\(option.title) appearance")
                .accessibilityLabel("\(option.title) appearance")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.primary.opacity(0.05))
        )
    }

    private func isSelected(_ appearance: AppDelegate.Appearance?) -> Bool {
        switch selection {
        // The "system" override also follows macOS, so we show it as "Auto".
        case nil, .system: appearance == nil
        default: appearance == selection
        }
    }
}
