package home

import (
	"git.buetow.org/dotfiles/gonf/paths"
	. "git.buetow.org/gonf/api"
)

// cosmicShortcuts is COSMIC's per-user shortcut config directory. COSMIC
// merges the files here over the system defaults in
// /usr/share/cosmic/com.system76.CosmicSettings.Shortcuts/v1.
const cosmicShortcuts = ".config/cosmic/com.system76.CosmicSettings.Shortcuts/v1"

// cosmicWindowRules is COSMIC's per-user window rules directory; its
// tiling_exception_custom adds to the system tiling_exception_defaults.
const cosmicWindowRules = ".config/cosmic/com.system76.CosmicSettings.WindowRules/v1"

// ghosttyDesktop is the desktop entry id of the Ghostty COPR package.
const ghosttyDesktop = "com.mitchellh.ghostty.desktop"

func (HomeTasks) OptsCosmic() TaskOptions { return TaskOptions{WhenLinux()} }

// Cosmic installs COSMIC custom shortcuts and makes Ghostty the default terminal (Linux).
//
// gonf owns the custom, system_actions and tiling_exception_custom files
// whole, so a shortcut or floating-window exception added in COSMIC
// Settings is overwritten on the next apply: add it to dotfiles/cosmic
// instead. custom binds Super+F1 to the COSMIC cheat sheet in ~/Notes;
// system_actions points Super+T at Ghostty; tiling_exception_custom keeps
// the cheat sheet popup floating on auto-tiled workspaces. The
// two terminal lines of the shared mimeapps.list (what COSMIC Settings →
// Default apps writes, used by Files' "Open in terminal") are owned
// line by line, leaving every other association to the desktop.
func (HomeTasks) Cosmic() {
	EnsureDir(DestHome(cosmicShortcuts), WithMode(0o755))
	for _, name := range List("custom", "system_actions") {
		InstallFile(DestHome(cosmicShortcuts+"/"+name),
			paths.Dot("cosmic/shortcuts/"+name), WithMode(0o644))
	}
	EnsureDir(DestHome(cosmicWindowRules), WithMode(0o755))
	InstallFile(DestHome(cosmicWindowRules+"/tiling_exception_custom"),
		paths.Dot("cosmic/window_rules/tiling_exception_custom"), WithMode(0o644))
	File(DestHome(".config/mimeapps.list"),
		WithKeyedLine("x-scheme-handler/terminal=", "x-scheme-handler/terminal="+ghosttyDesktop),
		WithKeyedLine("application/x-terminal-emulator=", "application/x-terminal-emulator="+ghosttyDesktop),
		WithMode(0o644))
}
