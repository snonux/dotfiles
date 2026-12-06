package home

import (
	. "git.buetow.org/gonf/api"
)

// f3sSyncthingID is the device ID of the Syncthing instance in the f3s k3s
// cluster (namespace services, conf/f3s/syncthing). Every laptop syncs with
// it as the hub; the laptops are not paired with each other.
const (
	f3sSyncthingID   = "HNUGJIZ-3PHEPZ6-FVUZ36L-3WLS3RJ-EEBK4GX-UCO4MYN-CAJIX3W-X65YYQA"
	f3sSyncthingName = "f3s.lan.buetow.org"
)

// syncthingFolder is one folder shared with the f3s hub, plus the home link
// that exposes it under a stable name (~/Notes, ~/Documents).
type syncthingFolder struct {
	id, label string
	dir       string // below ~/Syncthing
	link      string // home-relative link name
	target    string // link target, relative to the home
}

// syncthingFolders are the folders every workstation syncs. The IDs are the
// ones earth and the f3s hub already use. Notes carries the Obsidian vault
// (~/Notes points into it); Documents carries Keepass/master.kdbx, the
// foostore database (see home_foostore). Phone DCIM folders, GosDir and
// "Sync with earth" stay earth-only.
var syncthingFolders = []syncthingFolder{
	{id: "zm6a3-56z9b", label: "Notes", dir: "Notes", link: "Notes", target: "Syncthing/Notes/Vault"},
	{id: "kat9b-q3qm2", label: "Documents", dir: "Documents", link: "Documents", target: "Syncthing/Documents"},
}

func (HomeTasks) OptsSyncthing() TaskOptions {
	// Apply conf's system_syncthing first: it starts syncthing@paul.
	return TaskOptions{WhenLinux(), WhenHostnameIn("earth", "zen")}
}

// Syncthing pairs the user's Syncthing with the f3s hub and shares Notes and Documents (earth, zen).
//
// Syncthing talks to the running daemon (conf's system_syncthing) through
// "syncthing cli", so the daemon keeps owning config.xml. Each step is
// guarded by a read of the live config, so an apply on an already paired host
// (earth) changes nothing. The f3s device is added with the "dynamic"
// address first; syncthingHubAddresses then adds the direct NodePort path.
// The hub has to accept the new device and share both folders with it once
// (conf/f3s/syncthing/README.md).
//
// Besides "dynamic" the hub device lists its direct path: the Local NodePort
// syncthing-lan (TCP 32200) on the three k3s nodes, reached over the wg2
// access VPN. The router PF, the r-node guards and NetworkPolicy
// syncthing-web admit exactly the laptops' wg2 addresses (earth 10.99.0.2,
// zen 10.99.0.4); whichever node hosts the pod answers.
//
// ~/Syncthing/<dir> and the Notes vault directory are created before the
// folders are added, so the home links (~/Notes, ~/Documents) never dangle.
// An empty real directory at a link path (Fedora's stock ~/Documents) is
// replaced; a non-empty one makes the apply fail and is left for the user.
func (HomeTasks) Syncthing() {
	ready := syncthingReady()
	device := Command("syncthing", List("cli", "config", "devices", "add",
		"--device-id", f3sSyncthingID, "--name", f3sSyncthingName),
		Unless("sh", List("-c", `syncthing cli config devices list | grep -qx "$1"`, "sh", f3sSyncthingID)),
		WithName("syncthing-device-f3s"), DependsOn(ready))
	// "addresses list" prints indexes, not values: read the device's JSON.
	for _, addr := range syncthingHubAddresses {
		Command("syncthing", List("cli", "config", "devices", f3sSyncthingID, "addresses", "add", addr),
			Unless("sh", List("-c", `syncthing cli config devices "$1" dump-json | grep -qF "\"$2\""`, "sh", f3sSyncthingID, addr)),
			WithName("syncthing-hub-address-"+addr), DependsOn(device))
	}
	for _, f := range syncthingFolders {
		syncthingFolderShare(f, device)
	}
}

// syncthingHubAddresses is the hub's direct path over wg2: the Local NodePort
// syncthing-lan on r0, r1 and r2 (conf f3s/syncthing).
var syncthingHubAddresses = List(
	"tcp://10.20.0.120:32200", "tcp://10.20.0.121:32200", "tcp://10.20.0.122:32200",
)

// syncthingReady waits up to a minute for the daemon's REST API, which a
// freshly started syncthing@paul opens a few seconds after systemd reports
// it active.
func syncthingReady() Resource {
	return Command("sh", List("-c",
		`i=0; until syncthing cli show system >/dev/null 2>&1; do i=$((i+1)); [ $i -ge 60 ] && exit 1; sleep 1; done`),
		Unless("sh", List("-c", "syncthing cli show system >/dev/null 2>&1")),
		WithName("syncthing-api-ready"))
}

// syncthingFolderShare adds folder f (path ~/Syncthing/<dir>, send-receive),
// shares it with the f3s hub, and links it into the home.
func syncthingFolderShare(f syncthingFolder, device Resource) {
	dir := EnsureDir(DestHome("Syncthing", f.dir), WithMode(0o755))
	linkTarget := EnsureDir(DestHome(f.target), WithMode(0o755), DependsOn(dir))
	folder := Command("syncthing", List("cli", "config", "folders", "add",
		"--id", f.id, "--label", f.label, "--path", "~/Syncthing/"+f.dir, "--type", "sendreceive"),
		Unless("sh", List("-c", `syncthing cli config folders list | grep -qx "$1"`, "sh", f.id)),
		WithName("syncthing-folder-"+f.id), DependsOn(device, dir))
	Command("syncthing", List("cli", "config", "folders", f.id, "devices", "add", "--device-id", f3sSyncthingID),
		Unless("sh", List("-c", `syncthing cli config folders "$1" devices list | grep -qx "$2"`, "sh", f.id, f3sSyncthingID)),
		WithName("syncthing-share-"+f.id), DependsOn(folder))
	Symlink(DestHome(f.link), f.target, DependsOn(linkTarget))
}
