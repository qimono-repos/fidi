# Ubuntu 26.10 upgrade — quantum readiness runbook

**Status:** Completed on `vps-ubuntu` (`srv2031295.hstgr.cloud`, Hostinger) on 2026-12-09.
**Result:** Ubuntu 26.04.1 LTS (resolute) → **Ubuntu 26.10 "Stonking Stingray" (stonking)**,
kernel `7.3.0-15-generic`, system Python **3.14.8**.

> This folder — `vps-ubuntu/` — documents **this** VPS. The runbook below is written so the
> same operation can be repeated on Qimono's **AWS VPS** and on **future** VPS hosts.

## Upgrade policy — LTS first, interim only as a last resort

This is the standing rule for the quantum-ready fleet. Always stay current, but choose the
target deliberately:

1. **Prefer the newest LTS that is quantum-ready.** LTS releases carry long support and are
   the default for always-on servers.
2. **Use a short-life interim release ONLY as a last resort** — when quantum readiness is
   needed and no quantum-ready LTS exists yet. **26.10 is exactly that case:** no quantum-ready
   LTS was available, so an interim release was the justified last resort.
3. **Keep moving forward.** On an interim release, plan the hop to the next LTS (`xx.04`) when
   it lands; interim releases have ~9 months of support and are stepping stones, not a home.

The script encodes this: `--policy` prints the rule plus a recommendation for the current host,
and `--preflight` prints the same recommendation inline. Ubuntu is LTS when `VERSION_ID` ends in
`.04`, interim when it ends in `.10`.

## 1. Why this upgrade — the quantum jump

The release upgrade was **required for quantum readiness**, not cosmetic. Ubuntu 26.10 ships a
newer Python and scientific/toolchain baseline that the Qimono quantum workspace
(Qiskit / Qiskit Aer / PennyLane, see `scripts/install-quantum-python.sh` and
`quantum-workspace/`) depends on going forward.

It is one step in a **larger plan: a quantum-ready Qimono fleet.** Every host —
Ubuntu laptops and VPSes, macOS, Windows — converges on the same quantum-capable toolchain
and the same post-quantum SSH bar (`fleet/SSH-POST-QUANTUM.md`). The VPS is the always-on
half of that fleet; keeping its base OS current is a prerequisite for that role.

Ubuntu 26.10 is an **interim** release (≈9 months of support), so this is a stepping stone,
not the final resting place. Track the next LTS (28.04) for long-term production stability.

## 2. TL;DR — reproduce on another VPS

On any Qimono Ubuntu VPS, from the dotfiles checkout:

```bash
cd ~/source/repos/qimono-repos/dotfiles
git pull --ff-only

# 1) Preflight: prints OS, reboot gate, swap, disk, backups, SSH anti-lockout state
sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --preflight

# 2) If a reboot is required (it usually is), reboot once, then re-run.
#    The release upgrade WILL refuse until this reboot is cleared.

# 3) Launch the release upgrade (non-interactive, detached in tmux + logged)
sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --run
tmux attach -t du26          # watch live (detach: Ctrl-b then d); or: tail -f /root/du-2610.log

# 4) After EXIT_CODE=0, reboot once more to boot the new kernel, then verify:
sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --verify
```

Keep the provider **web console / VNC / serial** open the whole time. Do not run this over a
flaky connection without it.

**Idempotent / quantum-ready floor.** The script defines a floor of `26.10` (the quantum-ready
baseline). Re-running `--run` on a host that is already `>= 26.10` prints
`System already updated to Ubuntu 26.10 or later` and exits `0` — it will **not** try to
re-upgrade. Note the *"or later"* wording: any newer Ubuntu satisfies the floor. To deliberately
move a host past the floor to the next offered release, pass `--force`.

## 3. The two-reboot model (and the "release doesn't appear" trap)

`do-release-upgrade -c` can report *"New release '26.10' available"* while the actual upgrade
still refuses with:

```
You have not rebooted after updating a package which requires a reboot.
Please reboot before upgrading.
```

That pending reboot (here from `libc6` + `dbus`) is the real reason a user sees the new release
"missing". It is not a missing mirror and **no mirror swap / `dd` workaround is needed** — the
release is on the standard archive (`http://archive.ubuntu.com/ubuntu/dists/stonking/Release`,
and `.../stonking-updates/.../dist-upgrader-all/current/stonking.tar.gz`, both HTTP 200).

Therefore the flow is **two reboots**:

1. **Pre-upgrade reboot** — clears the `reboot-required` gate so `do-release-upgrade` will run.
2. **Post-upgrade reboot** — boots the new kernel (here `7.3.0-15`) and finishes `libc6`/`dbus`.

On this VPS the agent (opencode) runs *on the box*, so each reboot ends the session. Plan for a
fresh session after each reboot, or drive it yourself with the commands above.

## 4. Pre-flight checklist

The script's `--preflight` automates these; understand them anyway:

| Check | Why it matters |
|-------|----------------|
| `cat /var/run/reboot-required` | Must be **absent** to upgrade. If present, reboot first. |
| Swap present | An OS upgrade is memory-heavy. This VPS had **no swap**; a 4 GiB `/swapfile` was added and persisted in `/etc/fstab`. |
| Disk headroom | Need several GB free for downloaded packages + unpack. (Had ~23–27 GB free.) |
| Config backups | Back up `/etc/resolv.conf`, `sshd_config`, apt sources, `fstab`, service units, and app env/secret file paths to `/root/upgrade-backup-<ts>/`. |
| SSH anti-lockout | If you log in as **root with a password**, a reset `sshd_config` could lock you out. Add `/etc/ssh/sshd_config.d/00-qimono-rootlogin.conf` with `PermitRootLogin yes` + `PasswordAuthentication yes`; validate with `sshd -t`. Drop-ins survive package upgrades. |
| Provider console | Have VNC/serial/console ready — the last line of defence if SSH does not return. |
| External-DNS services | Services that resolve external hostnames (here: MongoDB Atlas via `mongodb+srv://`) must be **re-verified after reboot**, because a reboot forces fresh DNS + connections. |

## 5. Procedure (what actually ran here)

1. Verified the release was reachable (Release + upgrader tarball return HTTP 200).
2. Added a 4 GiB swapfile and persisted it: `/swapfile none swap sw 0 0` in `/etc/fstab`.
3. Backed up configs to `/root/upgrade-backup-20261209T205554Z/`.
4. Added the SSH anti-lockout drop-in and validated `sshd -t`.
5. Rebooted (reboot #1) to clear the `libc6`/`dbus` gate.
6. After reboot, launched the upgrade detached in tmux, non-interactive, logged:

   ```bash
   export DEBIAN_FRONTEND=noninteractive
   do-release-upgrade -f DistUpgradeViewNonInteractive \
     > /root/du-2610.log 2>&1
   ```

   Detail lives in `/var/log/dist-upgrade/main.log`. `EXIT_CODE=0` in `/root/du-2610.log`
   means success. The only `ERROR` seen (`failed to import AptClone`) is benign.
7. Rebooted (reboot #2) to boot kernel `7.3.0-15`.
8. Verified the result (section 6).

## 6. Verification (post-upgrade)

```bash
grep -E 'PRETTY_NAME|VERSION_ID|VERSION_CODENAME' /etc/os-release   # Ubuntu 26.10 / stonking
uname -r                                                           # 7.3.0-15-generic
python3 --version                                                  # Python 3.14.x
swapon --show                                                      # /swapfile 4G
systemctl is-active porketo-api
curl -s http://127.0.0.1:8080/ready                               # {"status":"ready","database":"porketo"}
test -f /var/run/reboot-required && echo "reboot STILL required" || echo "no reboot needed"
getent hosts archive.ubuntu.com && getent hosts ac-ohylfp5-shard-00-00.8l0r8av.mongodb.net
```

Expected on this VPS (recorded 2026-12-09):

```
PRETTY_NAME="Ubuntu 26.10"   VERSION_CODENAME=stonking
kernel 7.3.0-15-generic
Python 3.14.8
porketo-api active, /ready -> ready (database porketo)
no reboot needed
```

## 7. Rollback and recovery

- A failed upgrade does not automatically revert. Use the provider's **snapshot** restore if
  available; otherwise the upgrade is generally forward-only.
- If SSH breaks: use the provider console; the `sshd` drop-in forces root login so the failure
  is likely network, not auth.
- Restore any config from `/root/upgrade-backup-<ts>/` (e.g. re-copy `porketo.service`,
  `qimono-code-server.service`, `resolv.conf`).
- Full upgrade logs: `/var/log/dist-upgrade/main.log` and `/var/log/dist-upgrade/apt.log`.

## 8. Pitfalls and lessons (learned the hard way)

- **Reboot gate masquerades as "release missing."** Always check `/var/run/reboot-required`
  before blaming mirrors/DNS.
- **No swap on a 3.8 GiB host.** Add swap before a distro upgrade.
- **Root + password SSH is a lockout risk.** Keep an `sshd_config.d` drop-in with
  `PermitRootLogin yes` during the operation, and re-verify after.
- **Re-verify external-DNS services after reboot.** Here `porketo-api` `/ready` had been green
  only on a *cached* MongoDB connection; fresh lookups failed because the `mongodb+srv` URI had
  a hostname typo (`ohlyfp5` vs `ohylfp5`, and cluster `810r8av` vs `8l0r8av`). Fixed to the
  correct SRV host and re-verified on a fresh connection **before** the upgrade so the service
  survived the reboots. Hidden latent breakage surfaces at reboot time — fix it first.
- **Interim release = 9-month support.** 26.10 is a stepping stone toward the next LTS.
- **Benign noise:** `failed to import AptClone` in `main.log` is harmless.

## 9. Reuse matrix — this VPS vs AWS vs future

| Concern | This Hostinger VPS | Qimono AWS VPS | Future VPS |
|---------|--------------------|----------------|-----------|
| Run the same script | `upgrade-ubuntu-release.sh` | same | same |
| Reboot/console safety net | Hostinger VNC | **EC2 Serial Console / get-system-log**, keep an Elastic IP | provider console |
| Pre-reboot snapshot | provider snapshot | **EBS snapshot** of the root volume | provider snapshot |
| Networking to re-verify | Atlas SRV + archive DNS | Security group egress (443/27017), route table, ENI/EIP | firewall + DNS |
| Machine pack | `vps-ubuntu/` | likely `vps-ubuntu/` (reuse) or a new `vps-aws/` | clone `vps-ubuntu/` |
| Quantum workspace | `install-quantum-python.sh` | same | same |
| SSH bar | `fleet/SSH-POST-QUANTUM.md` | same | same |

For AWS specifically, before running:

1. **Snapshot the EBS root volume** (and note the AMI/launch template).
2. Confirm the **EC2 Serial Console** is enabled and you have its password, or you can read the
   system log — your fallback if SSH dies.
3. Confirm **Security Group egress** allows 80/443 (apt) and 27017 to Atlas; confirm the public
   IPv4 is an **Elastic IP** so a stop/start does not change it.
4. Then run the same `--preflight` → reboot → `--run` → `--verify` flow.

## 10. Fleet linkage

This runbook is the VPS half of the **quantum-ready Qimono fleet** plan:

- `fleet/` — one-URL bootstrap for new machines (Guix-first Linux, Homebrew macOS, winget Windows).
- `fleet/SSH-POST-QUANTUM.md` — post-quantum SSH bar for all machines.
- `vps-ubuntu/` (this pack) — the always-on server runtime and quantum workspace.
- `ubuntu-len-yog-AMD64/` and `ubuntu-len-yog-ARM64/` — laptop quantum packs.

Bring the next VPS base OS to the same quantum-ready baseline with this runbook, then run
`scripts/provision-vps.sh` and the quantum workspace install to converge the rest of the stack.
