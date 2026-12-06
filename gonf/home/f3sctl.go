package home

import (
	"git.buetow.org/dotfiles/gonf/paths"
	. "git.buetow.org/gonf/api"
)

// f3sctlVersion is the released f3sctl the workstations run. Bump it after
// tagging a new release in ~/git/f3sctl.
const f3sctlVersion = "v0.13.0"

func (HomeTasks) OptsF3sctl() TaskOptions {
	return TaskOptions{WhenLinux(), WhenHostnameIn("earth", "zen")}
}

// F3sctl installs the f3sctl CLI, its config and the Shelly CA (earth, zen).
//
// The binary is "go install git.buetow.org/f3sctl/cmd/f3sctl@<f3sctlVersion>"
// into ~/go/bin, skipped when that binary already reports the version. On
// earth a "mage install" from the checkout in ~/bin comes first on PATH and
// wins; ~/go/bin is the fallback there.
//
// The config (~/.config/f3sctl.json) routes shutdowns and wakes from off the
// lab LAN through the API on pi0/pi1 and talks to the Shelly plugs over HTTPS,
// trusting only the f3s Shelly CA (public certificate). It names two
// secrets that never live in git, kept at 0600 when present:
//   - ~/.f3sctl-apikey: this workstation's OWN API key. Issue one per host
//     (f3sctl docs/API-KEYS.md): generate it on the host and append it with
//     a label to /var/db/f3sctl/apikey on both pi0 and pi1.
//   - ~/.shelly_plug: the Shelly digest password, copied by hand (scp).
func (HomeTasks) F3sctl() {
	bin := DestHome("go/bin/f3sctl")
	Command("go", List("install", "git.buetow.org/f3sctl/cmd/f3sctl@"+f3sctlVersion),
		Unless("sh", List("-c", `"$1" version 2>/dev/null | grep -qx "f3sctl $2"`, "sh", bin, f3sctlVersion)),
		WithName("f3sctl-install"))
	InstallFile(DestHome(".config/f3sctl.json"), paths.Dot("f3sctl/f3sctl.json"), WithMode(0o600))
	EnsureDir(DestHome(".config/f3sctl"), WithMode(0o700))
	InstallFile(DestHome(".config/f3sctl/shelly-ca.pem"), paths.Dot("f3sctl/shelly-ca.pem"), WithMode(0o644))
	for _, secret := range List(".f3sctl-apikey", ".shelly_plug") {
		WhenPathExists(DestHome(secret), func() {
			EnsureFile(DestHome(secret), WithMode(0o600))
		})
	}
}
