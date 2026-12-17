import Testing
@testable import Ghostty

@Suite
struct CommandHelpBarTests {
    @MainActor @Test func entriesUseConfiguredShortcuts() throws {
        let config = try TemporaryConfig("""
        keybind = clear
        keybind = super+t=new_tab
        keybind = super+shift+p=toggle_command_palette
        """)

        let entries = CommandHelpEntry.entries(config: config)

        // The order follows the command list, not the config.
        #expect(entries.map(\.action) == ["toggle_command_palette", "new_tab"])
        #expect(entries.map(\.shortcut) == ["⇧⌘P", "⌘T"])
    }

    @MainActor @Test func entriesSkipCommandsWithoutShortcut() throws {
        let config = try TemporaryConfig("keybind = clear")
        #expect(CommandHelpEntry.entries(config: config).isEmpty)
    }

    @MainActor @Test func defaultConfigShowsAllCommands() throws {
        let config = try TemporaryConfig("")
        let entries = CommandHelpEntry.entries(config: config)
        #expect(entries.map(\.action) == CommandHelpEntry.commands.map(\.action))
    }
}

@Suite
struct DefaultThemeTests {
    @Test func emptyConfigUsesDefaultColors() throws {
        let config = try TemporaryConfig("")
        let cfg = try #require(config.config)
        #expect(Ghostty.DefaultTheme.usesDefaultColors(cfg))
    }

    @Test func customBackgroundIsNotDefault() throws {
        let config = try TemporaryConfig("background = #000000")
        let cfg = try #require(config.config)
        #expect(!Ghostty.DefaultTheme.usesDefaultColors(cfg))
    }

    @Test func customForegroundIsNotDefault() throws {
        let config = try TemporaryConfig("foreground = #00ff00")
        let cfg = try #require(config.config)
        #expect(!Ghostty.DefaultTheme.usesDefaultColors(cfg))
    }

    /// The theme names must match theme files that ship with Ghostty. The default
    /// conditional state is light, so the light theme must change the colors.
    @Test func themePairLoadsBundledThemes() throws {
        let config = try TemporaryConfig(Ghostty.DefaultTheme.configText)
        let cfg = try #require(config.config)
        #expect(config.errors.isEmpty)
        #expect(!Ghostty.DefaultTheme.usesDefaultColors(cfg))
    }
}
