# dotfiles

My dotfiles, deployed locally or over ssh with [gonf](https://github.com/snonux/gonf).

## Layout

| Dir | Contents |
|---|---|
| `bash/` | `bash_profile`, `bashrc` |
| `fish/` | `conf.d/`, `completions/`, `functions/` (fzf.fish plugin) |
| `zsh/` | zsh config (no gonf task) |
| `ghostty/` | ghostty terminal config |
| `gitsyncer/` | gitsyncer config |
| `gonf/` | gonf recipes for this repo, see [gonf/README.md](gonf/README.md) |
| `helix/` | helix editor config |
| `hexai/` | hexai config |
| `lazygit/` | lazygit config |
| `opencode/` | opencode config |
| `pipewire/` | high-res `pipewire.conf` (earth only) |
| `signature/` | mail signature (file) |
| `ssh/` | `~/.ssh/config` |
| `sway/`, `waybar/` | sway `config.d/`, waybar config |
| `systemd-user/` | raw user units: `quicklog-drain` and `protonbridge-k3s-tunnel` (earth), `goprecords-upload-{earth,zen}`; `home-backup` legacy (removed by gonf) |
| `taskwarrior/` | `taskrc` |
| `timesamurai/` | timesamurai config |
| `tmux/` | `tmux.conf`, `tmux.local.conf`, `tmux.rocky.conf` |
| `scripts/` | installed to `~/scripts` |
| `prompts/` | agent commands and skills |
| `notes/` | dated review notes |
| `plans/` | dated plans and runbooks |
| `vale.ini` | vale config |

## Deploy

`gonf.sh` runs the recipes with `go run` from `gonf/`. Works from any cwd; relative path args resolve against `gonf/`.

```sh
./gonf.sh -list                    # all tasks
./gonf.sh -n home                  # dry-run
./gonf.sh home                     # unprivileged home configuration
./gonf.sh home_aerc                # aerc + k3s Proton Bridge tunnel (earth only)
./gonf.sh home_goprecords_upload # user upload timer; apply conf system_uptimed first (earth/zen)
(cd ~/git/conf && ./gonf.sh -privilege=sudo workstation) # system configuration and Fedora packages
./gonf.sh home_helix home_tmux     # single tasks
./gonf.sh -profile=freebsd home    # override profile detection
./gonf.sh push paul@rocky home     # remote: plan streamed over ssh
./gonf.sh push -- -p 2222 user@host home_tmux
```

`push` installs or upgrades gonf on the target first. `gonf` must be on the PATH of a non-interactive ssh session there.

## Tasks

Guards are serializable and evaluated on the destination (gonf >= v0.19.0), so a pushed plan honours the target's OS and profile. `-list` shows every task; one whose guard fails on this machine gets a `[destination-guarded: <guard>]` suffix (try `-profile=other -list`).

| Task | Does | Applies to |
|---|---|---|
| `home` | every `home_*` task except `home_goprecords_upload` and those of the web terminal (`home_term`, `home_aerc_term`) | all |
| `home_aerc` | aerc and its tunnel to the Proton Bridge in k3s | Linux, hostname earth |
| `home_aerc_term` | aerc's Proton Bridge account in the web terminal | Linux with `/run/secrets/protonbridge/password` |
| `home_agents` | links `commands/`, `skills/` of `~/Notes/Prompts` into `~/.cursor`, `~/.claude`, `~/.agents`, `~/.opencode`, `~/.amp`, `~/.pi` (if present); `~/.codex/prompts` | all; skipped if `~/Notes/Prompts` missing on controller |
| `home_assistants` | installs `~/.config/assistants/config.toml` (no secret in it) | Linux, hostname earth |
| `home_bash` | symlinks `~/.bash_profile`, `~/.bashrc` | all |
| `home_calendar` | syncs `~/.calendar` from `~/git/conf_private/dotfiles/calendar` | all; skipped if that checkout is missing on controller |
| `home_f3sctl` | `go install`s f3sctl (pinned release) into `~/go/bin`, installs `~/.config/f3sctl.json` and the Shelly CA; keeps `~/.f3sctl-apikey` (per-host API key, issued on pi0/pi1) and `~/.shelly_plug` at 0600 when present (never in git) | Linux, hostname earth or zen |
| `home_fish` | symlinks `~/.config/fish/conf.d`, syncs `~/.config/fish/functions` (fzf.fish plugin) | all |
| `home_fish_completions` | syncs `~/.config/fish/completions` | all |
| `home_foostore` | `~/.config/foostore.json` (KeePass db in `~/Documents/Keepass`, synced by `home_syncthing`); keeps `~/.master.pass` at 0600 when present (copy it by hand, never in git) | Linux, hostname earth or zen |
| `home_ghostty` | syncs `~/.config/ghostty` | all |
| `home_cosmic` | installs COSMIC custom shortcuts (Super+F1 cheat sheet, floating via a tiling exception) and makes Ghostty the default terminal (Super+T, mimeapps.list) | Linux |
| `home_gitconfig` | global git config (user, delta, difftastic, `hx` editor) | all but macOS |
| `home_goprecords_upload` | hourly user timer uploading uptimed stats to goprecords; apply conf's `system_uptimed` first; earth also imports mega-m3-pro | Linux, hostname earth or zen |
| `home_gitsyncer` | symlinks `~/.config/gitsyncer` | all |
| `home_helix` | syncs `~/.config/helix` | all |
| `home_harper` | installs pinned `harper-ls` into `~/.local/bin` and removes a shadowing `~/.cargo/bin/harper-ls`; Helix config stays in `home_helix` | Linux, hostname earth or zen |
| `home_hexai` | syncs `~/.config/hexai` | Linux |
| `home_lazygit` | syncs `~/.config/lazygit` | all |
| `home_notes` | ensures `~/Notes` exists (creates only when missing; on earth/zen `home_syncthing` links it into the vault) | all |
| `home_syncthing` | pairs Syncthing with the f3s hub and shares Notes + Documents (`~/Notes`, `~/Documents` link into `~/Syncthing`); apply conf's `system_syncthing` first, then accept the device on the hub | Linux, hostname earth or zen |
| `home_opencode` | syncs `~/.config/opencode` | all |
| `home_pipewire` | installs `~/.config/pipewire/pipewire.conf` (0600) | Linux, hostname earth |
| `home_prompts` | alias of `home_agents` | all |
| `home_quickedit` | `~/QuickEdit` symlinks to data, Documents, dotfiles, gemtext, Notes, snippets, worktime | profile fedora, rocky, freebsd, darwin |
| `home_scripts` | syncs `~/scripts` (0750, prunes removed files) | all |
| `home_signature` | installs `~/.signature` | all |
| `home_ssh` | installs `~/.ssh/config` (0600) | all |
| `home_sway` | syncs `~/.config/sway/config.d`, `~/.config/waybar` | Linux |
| `home_systemd_user` | removes `home-backup` timer; on hostname earth installs `quicklog-drain` and generated `random-wallpaper` (hourly) | Linux |
| `home_taskwarrior` | installs `~/.taskrc` (Taskwarrior 3.x) | all |
| `home_term` | the `home_*` tasks of the web terminal container | all |
| `home_timesamurai` | syncs `~/.config/timesamurai` | all |
| `home_tmux` | syncs `~/.config/tmux` | all |
| `home_tmux_rocky` | alias of `home_tmux` | all |
| `home_vale` | symlinks `~/.vale.ini` | all |

Profile detection reads `/etc/os-release`; macOS reports `darwin`. FreeBSD has neither, so pass `-profile=freebsd`.

macOS works for a local run on the Mac and for `push you@mac home`: destination paths are recorded as `${HOME}/...` and expand to `/Users/<you>` there. There is no launchd backend, so `home_systemd_user` skips on a Mac. Symlink tasks (`home_bash`, `home_fish`, `home_gitsyncer`, `home_vale`, `home_agents`) point into `~/git/dotfiles` and `~/Notes/Prompts` on the destination, so a Mac needs those checkouts. lazygit on macOS reads `~/Library/Application Support/lazygit` unless `XDG_CONFIG_HOME` is set.

## Scripts

Installed by `home_scripts`. Quick hacks mostly.

| Script | Does |
|---|---|
| `ai` | editor AI prompt: `hx.hexai-prompt`, or `hx.nvim-copilot-prompt` on macOS |
| `audit-due` | lists git repos due for a code audit (churn since last `audit/<date>` tag) |
| `brokenlinkfinder` | crawls a site for broken links (Ruby) |
| `ai-usage` | prints subscription usage (Codex, Claude Code, Grok and Amp); JSON, per-window remaining percentages and a tmux status segment (`--format tmux`), cached with `--max-age` (the tmux status bar refreshes it every 5 minutes) |
| `gvim` | opens helix in a new ghostty window (qutebrowser editor hook) |
| `home-backup` | rsyncs `$HOME` with excludes into the host's own encrypted f2 dataset, `/data/enc/<short hostname>-backup` (`earth-backup`, `zen-backup`); a new host needs `doas zfs create -o compression=zstd zdata/enc/<host>-backup` plus `chown paul:paul` and `chmod 700` on f2 first; manual (timer removed by `home_systemd_user`) |
| `hx.prompt` | reads a prompt in a tmux split with helix |
| `hx.aichat-prompt`, `hx.chatgpt-prompt`, `hx.hexai-prompt`, `hx.nvim-copilot-prompt` | pipe an `hx.prompt` prompt to aichat, chatgpt, hexai or nvim Copilot |
| `hx.goformatter` | `goimports \| gofumpt` |
| `immich-export` | exports Immich assets per account and date range |
| `immich-upload` | uploads images to Immich, skipping SHA1 duplicates |
| `pihole-dns-toggle` | toggles Pi-hole DNS for the active NetworkManager connection |
| `quicklog-drain` | imports Quicklog notes from Garage S3 directly into taskwarrior (no local staging); run by its timer; lives under `scripts/quicklog/drain` with e2e beside it under `scripts/quicklog/e2e/` (`protocol-fake` vs `live-s3`; thin `scripts/quicklog-drain` / `scripts/quicklog-drain-e2e` wrappers preserve CLI paths). macOS (darwin) is not a drain host: the script exits 0 with a stderr notice before touching S3, so `ti`/`qi` on a Mac skip cleanly instead of failing on missing Garage credentials. Deploy note: `fish/conf.d` is a live symlink (applies immediately) while this script and the systemd units are gonf copies — deploy both together via `./gonf.sh home`, otherwise the import preflight warns about notes stranded in `~/Notes/Quicklog` |
| `randomnote.rb` | prints a random line from the foo.zone notes or a local book text |
| `random-wallpaper.sh` | sets a random GNOME or COSMIC wallpaper; run hourly by `random-wallpaper.timer` (earth only) |
| `screenshot` | flameshot wrapper: `full`, `screen`, `gui`; `-c` also copies the image to the clipboard |
| `sideload-koreader` | installs a KOReader APK over adb |
| `stabilize-video` | 2-pass vidstab + 4K HEVC encode (VAAPI, libx265 fallback) |
| `temp-backup` | rsyncs `~/Syncthing/Notes`, `~/Documents` to `f0.wg0:tempbackup` |
| `tmux-cycle-a-session` | cycles tmux sessions named `A-*` (`next`/`prev`) |
| `wol-f3s` | wake-on-LAN / shutdown for f0-f3 and the Pis |

## Conventions

- `tmux/tmux.conf` ends with a `%if "#{m:*rocky*,#{host}}"` block that sources `tmux.rocky.conf` (prefix `C-g`, red/orange theme). Same file on every host, tmux picks the overrides. Needs tmux >= 3.0.
- `home_tmux_rocky` is only a legacy alias of `home_tmux`; old invocations keep working.
- `prompts/skills/` holds the agent workflows. The former commands are manual-only
  skills (`are-you-sure`, `review-changes`, `work-on-tasks`); `commands/` is kept
  empty for agent setup compatibility. `~/Notes/Prompts` is a symlink to
  `prompts/`, and `home_agents` links it into each agent tool.
  `prompts/sharable.md` lists the skills fit to share.
- Source root is `~/git/dotfiles`. From another worktree `gonf.sh` sets `GONF_DOTFILES_ROOT` to that checkout.

## More

- [gonf/README.md](gonf/README.md): recipe layout, adding tasks, build/test
- [notes/skills-review-2026-06-19.md](notes/skills-review-2026-06-19.md)
- [notes/agents-history-analysis-2026-06-19.md](notes/agents-history-analysis-2026-06-19.md)
- [plans/f3s-skill-split-plan.md](plans/f3s-skill-split-plan.md)
- [plans/immich-3x-upgrade-runbook.md](plans/immich-3x-upgrade-runbook.md): Immich 2.7 to 3.0 upgrade on f3s, done 2026-07-18
