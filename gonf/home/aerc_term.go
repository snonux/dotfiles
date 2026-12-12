package home

import (
	"git.buetow.org/dotfiles/gonf/paths"
	. "git.buetow.org/gonf/api"
)

func (HomeTasks) OptsAercTerm() TaskOptions {
	return TaskOptions{WhenLinux()}
}

// AercTerm installs aerc's Proton Bridge account in the web terminal.
//
// The Bridge certificate names only 127.0.0.1, so the account keeps that
// address and a pod sidecar relays it to the in-cluster Service. The
// password is the read-only mount /run/secrets/protonbridge/password.
// This task does not create that file. On a host where the mount is
// absent, including earth, it installs nothing, so home_aerc is unchanged.
func (HomeTasks) AercTerm() {
	WhenPathExists("/run/secrets/protonbridge/password", func() {
		Dir(DestHome(".config/aerc"), WithMode(0o700))
		InstallFile(DestHome(".config/aerc/accounts.conf"),
			paths.Dot("aerc/accounts-term.conf"), WithMode(0o600))
		InstallFile(DestHome(".config/aerc/protonbridge-ca-bundle.pem"),
			paths.Dot("aerc/protonbridge-ca-bundle.pem"), WithMode(0o644))
		EnsureDir(DestHome("bin"), WithMode(0o755))
		InstallFile(DestHome("bin/aerc"), paths.Dot("aerc/aerc"), WithMode(0o755))
	})
}
