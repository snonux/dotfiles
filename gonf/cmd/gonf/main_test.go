package main

import (
	"context"
	"os"
	"os/exec"
	"path/filepath"
	"reflect"
	"slices"
	"strings"
	"syscall"
	"testing"
	"time"

	"git.buetow.org/gonf/api"
	"git.buetow.org/gonf/cli"
	"git.buetow.org/gonf/plan"
	"git.buetow.org/gonf/resource"
)

// The child starts with the checkout root and an isolated HOME set before
// paths package initialization, so plan recording is independent of the
// developer's dotfiles and optional private checkouts.
func TestHomeAndUploadPlans(t *testing.T) {
	if os.Getenv("GONF_TEST_HOME_PLAN") == "1" {
		checkHomeAndUploadPlans(t)
		return
	}
	output, err := runIsolated(t, "TestHomeAndUploadPlans", "GONF_TEST_HOME_PLAN=1")
	if err != nil {
		t.Fatalf("plan assertions failed: %v\n%s", err, output)
	}
}

// TestHomeTermPlan pins the web-terminal aggregate to the shell and tool
// tasks it lists. Desktop and earth-only tasks stay out of that plan.
func TestHomeTermPlan(t *testing.T) {
	if os.Getenv("GONF_TEST_HOME_TERM") == "1" {
		checkHomeTermPlan(t)
		return
	}
	output, err := runIsolated(t, "TestHomeTermPlan", "GONF_TEST_HOME_TERM=1")
	if err != nil {
		t.Fatalf("home_term plan assertions failed: %v\n%s", err, output)
	}
}

func TestHomeCLIPrivilege(t *testing.T) {
	if task := os.Getenv("GONF_TEST_CLI_TASK"); task != "" {
		if task == "privilege_probe" {
			// An unguarded root operation exercises the same CLI preflight
			// on hosts outside earth/zen. Drop root in this child when the
			// test suite itself is running as root.
			api.Task(task, "privilege preflight probe", func() { api.Package("uptimed") }, api.Privileged())
			if os.Geteuid() == 0 {
				if err := syscall.Setuid(65534); err != nil {
					t.Fatal(err)
				}
			}
		} else {
			registerTasks()
		}
		os.Args = []string{"gonf", "-n", task}
		os.Exit(cli.CLI())
	}

	output, err := runIsolated(t, "TestHomeCLIPrivilege", "GONF_TEST_CLI_TASK=home")
	if err != nil {
		t.Fatalf("gonf -n home failed: %v\n%s", err, output)
	}

	output, err = runIsolated(t, "TestHomeCLIPrivilege", "GONF_TEST_CLI_TASK=privilege_probe")
	if err == nil || !strings.Contains(string(output), "privilege mode is none") || !strings.Contains(string(output), "Package[uptimed]") {
		t.Fatalf("gonf -n privilege_probe: error = %v, output = %q; want privilege preflight failure for uptimed", err, output)
	}
}

func runIsolated(t *testing.T, testName string, extraEnv ...string) ([]byte, error) {
	t.Helper()
	root, err := filepath.Abs("../../..")
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, os.Args[0], "-test.run=^"+testName+"$")
	cmd.Env = append(append(os.Environ(), extraEnv...),
		"GONF_DOTFILES_ROOT="+root,
		"HOME="+t.TempDir(),
	)
	return cmd.CombinedOutput()
}

func checkHomeAndUploadPlans(t *testing.T) {
	registerTasks()

	store := plan.NewMemoryStore()
	home, err := api.RecordPlanTo("home-test", store, "home")
	if err != nil {
		t.Fatal(err)
	}
	// The aggregate must contain every registered home task except the
	// explicitly separate upload task, the web-terminal aggregate with its
	// own aerc task, and compatibility aliases.
	separate := api.List("home_goprecords_upload", "home_term", "home_aerc_term")
	var members []string
	for _, task := range api.Tasks() {
		if strings.HasPrefix(task.Name, "home_") && task.AliasOf == "" && !slices.Contains(separate, task.Name) {
			members = append(members, task.Name)
		}
	}
	expected, err := api.RecordPlanTo("home-test", plan.NewMemoryStore(), members...)
	if err != nil {
		t.Fatal(err)
	}
	if !reflect.DeepEqual(home, expected) {
		t.Error("home aggregate does not match the registered unprivileged home tasks")
	}
	for _, op := range home {
		if op.Elevate {
			t.Errorf("home contains privileged op %s", op.ID)
		}
		if strings.Contains(op.ID, "goprecords-upload-earth") || strings.Contains(op.ID, "goprecords-upload-zen") {
			t.Errorf("home contains upload op %s", op.ID)
		}
	}
	for _, suffix := range []string{"/.bashrc", "/.ssh/config", "/.config/tmux"} {
		if !hasPlanPath(home, suffix) {
			t.Errorf("home omits unprivileged resource ending %s", suffix)
		}
	}

	checkScriptsPlan(t, home, store)

	upload, err := api.RecordPlanTo("upload-test", plan.NewMemoryStore(), "home_goprecords_upload")
	if err != nil {
		t.Fatal(err)
	}
	for _, op := range upload {
		if op.Elevate {
			t.Errorf("upload contains privileged operation %s", op.ID)
		}
	}
	for _, task := range api.Tasks() {
		if strings.HasPrefix(task.Name, "pkg_") || strings.HasPrefix(task.Name, "system_") {
			t.Errorf("system task remains registered in dotfiles: %s", task.Name)
		}
	}
	if !hasPlanPath(upload, "/.local/bin/goprecords-upload-client.sh") {
		t.Error("upload omits its unprivileged client")
	}
}

// homeTermTasks is the web terminal's membership: the fish shell and the
// tools that container uses. Desktop and earth-only tasks are not members.
var homeTermTasks = []string{
	"home_bash",
	"home_fish",
	"home_fish_completions",
	"home_gitconfig",
	"home_gitsyncer",
	"home_helix",
	"home_hexai",
	"home_ghostty",
	"home_lazygit",
	"home_opencode",
	"home_scripts",
	"home_signature",
	"home_ssh",
	"home_taskwarrior",
	"home_timesamurai",
	"home_tmux",
	"home_vale",
	"home_notes",
	"home_aerc_term",
}

func checkHomeTermPlan(t *testing.T) {
	registerTasks()

	got, err := api.RecordPlanTo("home-term-test", plan.NewMemoryStore(), "home_term")
	if err != nil {
		t.Fatal(err)
	}
	want, err := api.RecordPlanTo("home-term-test", plan.NewMemoryStore(), homeTermTasks...)
	if err != nil {
		t.Fatal(err)
	}
	if !reflect.DeepEqual(got, want) {
		t.Error("home_term aggregate does not match its listed tasks")
	}
	for _, suffix := range []string{"/.bashrc", "/.config/fish/conf.d", "/.config/tmux"} {
		if !hasPlanPath(got, suffix) {
			t.Errorf("home_term omits resource ending %s", suffix)
		}
	}
	// home_sway and home_aerc stand in for the desktop and earth-only tasks
	// this aggregate must not run. home_aerc_term does install ~/.config/aerc
	// for the container, so the earth-only signal is the laptop tunnel and
	// the disabled local Bridge autostart, which that task does not install.
	for _, part := range []string{"/.config/sway/", "protonbridge-k3s-tunnel.service", "Proton Mail Bridge.desktop"} {
		if planPathContains(got, part) {
			t.Errorf("home_term includes excluded path %s", part)
		}
	}
	for _, excluded := range []string{"home_sway", "home_aerc"} {
		extraTasks := append(append([]string{}, homeTermTasks...), excluded)
		extra, err := api.RecordPlanTo("home-term-test", plan.NewMemoryStore(), extraTasks...)
		if err != nil {
			t.Fatal(err)
		}
		if reflect.DeepEqual(got, extra) {
			t.Errorf("home_term plan matches a plan that includes %s", excluded)
		}
	}
}

func planPathContains(ops []plan.Op, part string) bool {
	for _, op := range ops {
		if strings.Contains(op.Path, part) {
			return true
		}
	}
	return false
}

func hasPlanPath(ops []plan.Op, suffix string) bool {
	for _, op := range ops {
		if strings.HasSuffix(op.Path, suffix) {
			return true
		}
	}
	return false
}

// checkScriptsPlan pins packaged production files without applying to the host.
func checkScriptsPlan(t *testing.T, ops []plan.Op, store *plan.MemoryStore) {
	t.Helper()
	for _, op := range ops {
		if op.ID != "Directory[${HOME}/scripts]" {
			continue
		}
		payload := plan.PayloadOf[plan.SyncDirPayload](op)
		if op.Op != plan.KindSyncDir || op.Mode != "0700" || payload.FileMode != "0750" || payload.Glob || !op.Prune {
			t.Fatalf("scripts tree attributes: %+v, %+v", op, payload)
		}
		if !reflect.DeepEqual(payload.Exclude, []string{"tests", "quicklog", "quicklog-drain-e2e"}) {
			t.Fatalf("scripts exclusions: %v", payload.Exclude)
		}
		entries, ok := store.TreeBlob(op.Blob)
		if !ok {
			t.Fatal("missing scripts tree blob")
		}
		found := map[string]bool{}
		for _, entry := range entries {
			found[entry.Rel] = true
			if entry.Rel == "tests" || strings.HasPrefix(entry.Rel, "tests/") || entry.Rel == "quicklog" || strings.HasPrefix(entry.Rel, "quicklog/") || entry.Rel == "quicklog-drain-e2e" {
				t.Errorf("repo-only script entered blob: %s", entry.Rel)
			}
		}
		for _, name := range []string{"quicklog-drain", "taskwarrior-export-e2e", "lib/f3s-hosts.sh", "lib/immich.sh", "lib/e2e-assert.sh"} {
			if !found[name] {
				t.Errorf("scripts blob omits %s", name)
			}
		}
		for _, member := range ops {
			if member.ID == "Directory[${HOME}/scripts/quicklog]" && member.Mode == "0750" && reflect.DeepEqual(member.Deps, []string{op.ID}) {
				checkQuicklogTree(t, member, store)
				checkScriptsConvergence(t)
				return
			}
		}
		t.Fatal("quicklog tree must own its 0750 mode and depend on main sync")
	}
	t.Fatal("home omits scripts tree")
}

func checkQuicklogTree(t *testing.T, op plan.Op, store *plan.MemoryStore) {
	t.Helper()
	payload := plan.PayloadOf[plan.SyncDirPayload](op)
	if op.Op != plan.KindSyncDir || !op.Prune || payload.FileMode != "0750" || !reflect.DeepEqual(payload.Exclude, []string{"e2e"}) {
		t.Fatalf("quicklog tree attributes: %+v, %+v", op, payload)
	}
	entries, ok := store.TreeBlob(op.Blob)
	if !ok || len(entries) != 1 || entries[0].Rel != "drain" {
		t.Fatalf("quicklog tree must package only drain: %+v", entries)
	}
}

// checkScriptsConvergence applies only scripts into this child's isolated HOME.
func checkScriptsConvergence(t *testing.T) {
	t.Helper()
	dst := filepath.Join(os.Getenv("HOME"), "scripts")
	for _, name := range []string{"tests/local-note", "quicklog/e2e/local-note", "quicklog-drain-e2e", "stale", "quicklog/stale"} {
		path := filepath.Join(dst, name)
		if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, []byte("unmanaged"), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	planDir := t.TempDir()
	ops, err := api.RecordPlan("scripts-test", planDir, "home_scripts")
	if err != nil {
		t.Fatal(err)
	}
	for run := 0; run < 2; run++ {
		if err := plan.Apply(ops, plan.Facts{GOOS: "linux"}, planDir); err != nil {
			t.Fatal(err)
		}
		for _, name := range []string{"tests/local-note", "quicklog/e2e/local-note"} {
			data, err := os.ReadFile(filepath.Join(dst, name))
			if err != nil || string(data) != "unmanaged" {
				t.Fatalf("excluded %s changed: %q, %v", name, data, err)
			}
		}
		for _, name := range []string{"quicklog-drain-e2e", "stale", "quicklog/stale"} {
			if _, err := os.Stat(filepath.Join(dst, name)); !os.IsNotExist(err) {
				t.Fatalf("%s was not removed: %v", name, err)
			}
		}
		for name, mode := range map[string]os.FileMode{".": 0o700, "quicklog": 0o750, "quicklog/drain": 0o750, "lib/f3s-hosts.sh": 0o750, "tests/local-note": 0o600, "quicklog/e2e/local-note": 0o600} {
			info, err := os.Stat(filepath.Join(dst, name))
			if err != nil || info.Mode().Perm() != mode {
				t.Fatalf("%s mode: want %o, info %v, error %v", name, mode, info, err)
			}
		}
		if run == 1 && resource.AnyChanged("Directory["+dst+"]", "Directory["+dst+"/quicklog]", "File["+dst+"/quicklog-drain-e2e]") {
			t.Fatal("second scripts apply changed an already converged destination")
		}
	}
}
