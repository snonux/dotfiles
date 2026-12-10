package home

import . "git.buetow.org/gonf/api"

// harperLSVersion is the Harper release unpacked into ~/.local/bin.
// Bump it together with harperLSSHA256 after checking the x86_64 glibc asset
// from https://github.com/Automattic/harper/releases.
const harperLSVersion = "3.4.0"

// harperLSSHA256 is the sha256 of harper-ls-x86_64-unknown-linux-gnu.tar.gz
// for harperLSVersion. The archive contains a single harper-ls binary.
const harperLSSHA256 = "d80ca6f932ee04e9bebf41b9089cad472a64978ed45d7e01283d872346e6ed70"

// harperInstall unpacks the pinned release into ~/.local/bin/harper-ls.
// $1 is the version, $2 the sha256. $HOME is expanded by the destination
// shell: gonf does not expand ${HOME} inside command arguments.
const harperInstall = `set -eu
ver=$1
sum=$2
arch=$(uname -m)
if [ "$arch" != x86_64 ]; then
  printf 'harper-ls %s is published here for x86_64-unknown-linux-gnu; this host is %s\n' "$ver" "$arch" >&2
  exit 1
fi
dest="$HOME/.local/bin/harper-ls"
url="https://github.com/Automattic/harper/releases/download/v${ver}/harper-ls-x86_64-unknown-linux-gnu.tar.gz"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL -o "$tmp/harper-ls.tar.gz" "$url"
printf '%s  %s\n' "$sum" "$tmp/harper-ls.tar.gz" | sha256sum -c -
tar -xzf "$tmp/harper-ls.tar.gz" -C "$tmp" harper-ls
install -m 0755 "$tmp/harper-ls" "$dest"
"$dest" --version | grep -qx "harper-ls $ver"
`

func (HomeTasks) OptsHarper() TaskOptions {
	return TaskOptions{WhenLinux(), WhenHostnameIn("earth", "zen")}
}

// Harper installs harper-ls for Helix prose checks (earth, zen).
//
// The binary is the upstream x86_64 glibc release, unpacked into
// ~/.local/bin. Fedora has no harper package, and cargo install compiles a
// large Rust crate, so this stays a user-level download rather than a
// pkg_helix package. ~/.cargo/bin/harper-ls is removed afterwards: fish
// lists that directory before ~/.local/bin, and a cargo copy would shadow
// the pin. The install is skipped when ~/.local/bin/harper-ls already
// reports harperLSVersion; the cargo removal still runs, so a later
// cargo install cannot put the shadow back without the next apply
// clearing it. home_helix already points languages.toml at harper-ls.
// Markdown's file-types include txt, so both .md and .txt are checked.
func (HomeTasks) Harper() {
	dir := EnsureDir(DestHome(".local/bin"), WithMode(0o755))
	install := Command("sh", List("-c", harperInstall, "sh", harperLSVersion, harperLSSHA256),
		Unless("sh", List("-c", `bin="$HOME/.local/bin/harper-ls"; "$bin" --version 2>/dev/null | grep -qx "harper-ls $1"`, "sh", harperLSVersion)),
		DependsOn(dir),
		WithName("harper-ls-install"))
	NoFile(DestHome(".cargo/bin/harper-ls"), DependsOn(install))
}
