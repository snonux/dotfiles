package home

import (
	"git.buetow.org/dotfiles/gonf/paths"
	. "git.buetow.org/gonf/api"
)

func (HomeTasks) OptsAssistants() TaskOptions {
	return TaskOptions{WhenLinux(), WhenHostnameIn("earth")}
}

// Assistants installs the terminal client's connection to the f3s
// server (Linux, earth).
//
// The file holds no secret: the password stays in foostore and the
// client reads it per run through password_cmd. The directory also
// holds release.jks (the F-Droid release key); only config.toml is
// managed here, never the directory as a whole.
func (HomeTasks) Assistants() {
	InstallFile(DestHome(".config/assistants/config.toml"), paths.Dot("assistants/config.toml"), WithMode(0o600))
}
