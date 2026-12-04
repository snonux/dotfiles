# Out-of-Memory Kills and Desktop Shared Memory

What to check when GNOME says "Device memory is nearly full" on the Fedora
laptop (`earth`), and the `gnome-shell` graphics-buffer leak found on
2026-12-04. The same authorization rules as the RAM workflow apply.

## The warning means a process was killed

gsd-housekeeping shows two unrelated notifications:

| Notification | German | Meaning |
|---|---|---|
| "Device memory is nearly full. X was using a lot of memory and was forced to stop." | "Der Gerätespeicher ist beinahe voll. …" | RAM: the kernel OOM-killed a process |
| "Low Disk Space on …" | "Wenig Speicherplatz …" | Disk: see [disk-space.md](disk-space.md) |

List the kills of the current boot:

```sh
journalctl -b -k -g 'Out of memory: Killed|Memory cgroup out of memory' -o short-iso
journalctl -b -k -g 'oom-kill:constraint'
```

- `constraint=CONSTRAINT_NONE … global_oom` — the whole machine ran out.
  The victim is the largest eligible process, not necessarily the cause.
- `constraint=CONSTRAINT_MEMCG` — one cgroup hit its own `MemoryMax` (for
  example a `systemd-run` scope with a limit). The machine was fine.

The process named in "X invoked oom-killer" is only whoever asked for memory
at that moment (often `gsd-housekeepin` or `gmain`); it is not the culprit.

## Swap that no process owns

When swap is heavily used but the per-process `VmSwap` values add up to far
less, the rest is shared memory: tmpfs files, memfds, or GPU buffers (i915
objects are shmem-backed). htop draws this as the purple/magenta part of the
memory bar (`Shmem` in `/proc/meminfo`). Rank cgroups instead of processes:

```sh
cd /sys/fs/cgroup/user.slice/user-$(id -u).slice/user@$(id -u).service
find . -name memory.swap.current | while read -r f; do
  v=$(cat "$f"); [ "$v" -gt 209715200 ] &&
    echo "$((v/1048576)) MB swap  ${f%/memory.swap.current}"
done | sort -rn | head
```

`df -h -t tmpfs` rules tmpfs files in or out.

## gnome-shell graphics-buffer leak

Seen with gnome-shell/mutter 51.1 on Intel Iris Xe (i915), no extensions
enabled: after 7 days of uptime the shell held 13.9 GB of GPU buffers, of
which about 310 MB was resident and 13 GB sat in swap. Cause and trigger are
unknown; it did not grow during a 5-minute sample, so it likely grows in
steps on some event. A fresh shell starts at about 190 MB.

Measure it (the same client shows up on several fds, hence `sort -u`):

```sh
p=$(pgrep -x gnome-shell | head -1)
grep -h -E 'drm-(total|resident)-system0' /proc/$p/fdinfo/* | sort -u
```

`/sys/kernel/debug/dma_buf/bufinfo` (root) totals the buffers shared in from
applications. If that is small, the memory is the shell's own.

Ways to get the RAM back:

- **Log out and back in.** The only real fix; the shell cannot be restarted
  in place on Wayland. This closes every graphical app, so the user does it.
  tmux and its panes survive because lingering is on
  (`loginctl show-user "$USER" -p Linger`); check that first, because
  without it the logout kills tmux. Afterwards: `tmux attach`.
- **Force it to disk swap** as a stopgap, which frees RAM but fills swap:
  `echo 12G > …/session.slice/org.gnome.Shell@user.service/memory.reclaim`.

## Swap layout on earth

Since 2026-12-04 zram is disabled (`/etc/systemd/zram-generator.conf` has no
`[zram0]` section) and the only swap is the 16 GB disk-backed `/swapfile`
from `/etc/fstab`. Reason: zram keeps swapped pages compressed in RAM, so
13 GB of leaked buffers still cost 6.3 GB of physical memory. `zramctl`
should print nothing after a reboot; if a device with a `[SWAP]` mountpoint
shows up, the config was reverted.
