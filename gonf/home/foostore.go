package home

import (
	"git.buetow.org/dotfiles/gonf/paths"
	. "git.buetow.org/gonf/api"
)

func (HomeTasks) OptsFoostore() TaskOptions {
	// The database arrives through home_syncthing's Documents folder.
	return TaskOptions{WhenLinux(), WhenHostnameIn("earth", "zen")}
}

// Foostore installs ~/.config/foostore.json for the KeePass backend (earth, zen).
//
// Foostore uses foostore's built-in KeePass path, ~/Documents/Keepass/master.kdbx,
// which home_syncthing keeps in sync through the f3s hub, so every
// workstation reads and writes the same database. The config names
// ~/.master.pass as the passphrase file; that file is a secret and never
// lives in git: copy it from an existing workstation by hand (scp, mode
// 0600). When it is present its mode is kept at 0600, which foostore's
// machine reads require. The binary itself comes from "go install" in
// ~/git/foostore and the fish integration from home_fish (conf.d/foostore.fish).
func (HomeTasks) Foostore() {
	InstallFile(DestHome(".config/foostore.json"), paths.Dot("foostore/foostore.json"), WithMode(0o600))
	WhenPathExists(DestHome(".master.pass"), func() {
		EnsureFile(DestHome(".master.pass"), WithMode(0o600))
	})
}
