import Foundation
import GhosttyKit

extension Ghostty {
    /// A built-in light/dark theme pair. We use it when the user configuration sets
    /// no theme and no colors, so that the terminal colors follow the light or dark
    /// appearance of the app. Without it, only the window chrome changes and the
    /// terminal stays dark.
    ///
    /// We load this pair before the user configuration. Thus a `theme`, `background`
    /// or `foreground` in the user configuration always wins.
    enum DefaultTheme {
        /// The theme used in light mode. It ships with Ghostty.
        static let light = "GitHub Light Default"

        /// The theme used in dark mode. It has the same colors as the default Ghostty colors.
        static let dark = "Ghostty Default Style Dark"

        /// The configuration text that sets the theme pair.
        static var configText: String {
            "theme = light:\(light),dark:\(dark)\n"
        }

        /// Return the path of a configuration file that sets the theme pair, or nil if
        /// we must not use it.
        ///
        /// - Parameter loadUserFiles: Loads the user configuration into a config. We use
        ///   it to make sure that the user configuration does not set its own colors.
        static func configFile(loadUserFiles: (ghostty_config_t) -> Void) -> String? {
            // The theme files ship in the app bundle. If they are missing, loading the
            // pair would only show a "theme not found" error.
            guard themesExist() else { return nil }

            // If the user sets their own colors, we do nothing. For example, a user
            // that sets only `background = #000000` must not get light text colors.
            guard userConfigUsesDefaultColors(loadUserFiles: loadUserFiles) else { return nil }

            return writeConfigFile()
        }

        /// Returns true if the given finalized config has the same background and
        /// foreground colors as a config with no values set.
        static func usesDefaultColors(_ config: ghostty_config_t) -> Bool {
            guard let defaults = ghostty_config_new() else { return false }
            defer { ghostty_config_free(defaults) }
            ghostty_config_finalize(defaults)

            return ["background", "foreground"].allSatisfy { key in
                guard let value = color(config, key: key),
                      let defaultValue = color(defaults, key: key) else { return false }
                return value == defaultValue
            }
        }

        private static func userConfigUsesDefaultColors(loadUserFiles: (ghostty_config_t) -> Void) -> Bool {
            guard let probe = ghostty_config_new() else { return false }
            defer { ghostty_config_free(probe) }
            loadUserFiles(probe)
            ghostty_config_finalize(probe)
            return usesDefaultColors(probe)
        }

        private static func themesExist() -> Bool {
            guard let themes = Bundle.main.resourceURL?
                .appendingPathComponent("ghostty/themes", isDirectory: true) else { return false }
            return [light, dark].allSatisfy { name in
                FileManager.default.fileExists(atPath: themes.appendingPathComponent(name).path)
            }
        }

        /// Write the config text to a file in the caches folder. We only write when the
        /// contents change.
        private static func writeConfigFile() -> String? {
            let fm = FileManager.default
            guard let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
            let directory = caches.appendingPathComponent(
                Bundle.main.bundleIdentifier ?? "com.mitchellh.ghostty",
                isDirectory: true)
            let file = directory.appendingPathComponent("default-theme.ghostty")

            if (try? String(contentsOf: file, encoding: .utf8)) == configText {
                return file.path
            }

            do {
                try fm.createDirectory(at: directory, withIntermediateDirectories: true)
                try configText.write(to: file, atomically: true, encoding: .utf8)
            } catch {
                logger.warning("failed to write default theme config: \(error, privacy: .public)")
                return nil
            }

            return file.path
        }

        private struct RGB: Equatable {
            let r: UInt8
            let g: UInt8
            let b: UInt8
        }

        private static func color(_ config: ghostty_config_t, key: String) -> RGB? {
            var v = ghostty_config_color_s()
            guard ghostty_config_get(config, &v, key, UInt(key.lengthOfBytes(using: .utf8))) else { return nil }
            return RGB(r: v.r, g: v.g, b: v.b)
        }
    }
}
