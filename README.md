# dom0

My QubesOS setup: admin scripts and config that run in dom0, and Salt states
that set up the templates and qubes.

The repo is edited in the `dev` qube (`/home/user/dev/dom0`) and copied into
dom0 at `~/dom0`.

## Layout

| Folder | Runs in | What it holds |
| --- | --- | --- |
| `bootstrap/` | dom0 | `sync-from-dev`, `sync-to-dev` (copy the repo between dev and dom0), `install` |
| `dom0/bin/` | dom0 | `qube_*` utilities |
| `dom0/lib/` | dom0 | `qubes_functions`, sourced by the scripts in `dom0/bin` |
| `dom0/etc/` | dom0 | Qubes policy and GUI config files |
| `dom0/xfce/` | dom0 | XFCE setup scripts |
| `dom0/third-party/` | dom0 | Scripts from elsewhere (source URL in each file) |
| `wallpapers/` | dom0 | Desktop background images (gitignored until organized) |
| `salt/` | dom0 → VMs | Salt formulas; copied to `/srv/user_salt` by `bootstrap/install` |
| `salt/<formula>/files/` | VMs | Files a formula installs, including the VM utilities in `salt/utils/files/` |
| `extras/` | elsewhere | Setup scripts for Raspberry Pi and Ubuntu, not used by Qubes |

Scripts in `dom0/bin` find `dom0/lib` relative to their own location, so they
work from PATH or through a symlink.

## Formulas

| Formula | Target | Status |
| --- | --- | --- |
| `backup` | dom0, debian-13-xfce-backup, backup (`backup.top`) | Creates the backup qube: template with rclone, fuse3 and sshd; installs `mount-backup` |
| `utils` | AppVMs (no top file yet) | Installs VM utilities into `/usr/local` |
| `localhub` | dom0, debian-13-xfce-ansible, ansible-ctl (`localhub.top`) | Creates the ansible-ctl qube for the localhub Ansible project: template packages, firewall, SSH key, Vault password, `~/bin/firstRun` setup script |
| `gis` | dom0, debian-13-xfce-gis, gis-desktop, gis-server (`gis.top`) | Creates the GIS template (QGIS, GDAL, Docker, PostgreSQL/PostGIS, Python 3, uv, gvim, nemo) and two qubes: gis-server runs PostgreSQL with a `gis` PostGIS database, gis-desktop reaches it at `localhost:5432` over qrexec; both get the vim dotfiles. Replaces `dom0/bin/qube_make_gis` |
| `dotfiles.vim` | AppVMs with vim or gvim (via `gis`) | Shared state, not a qube: installs `~/.vimrc` and `~/.gvimrc` |
| `dotfiles.tmux` | AppVMs with tmux (not included anywhere yet) | Shared state, not a qube: installs `~/.tmux.conf`. `_screenrc` is kept in `salt/dotfiles/files/` but no state uses it yet |
| `nemo` | Templates with nemo installed (via `gis`) | Adds the "Copy to VM" and "Move to VM" actions to nemo's right-click menu; not a qube of its own |
| `congy`, `email`, `printer`, `vpn` | — | `files/` only; `init.sls` still to write |

## Secrets

`*.secret`, `*.secrets` and `*.remmina` files sit next to the scripts that use
them and are gitignored. `sync-from-dev` copies them to dom0; `bootstrap/install`
does not copy them into `/srv/user_salt`.

## Setup in dom0

First time, fetch the sync script from dev, then copy the whole repo:

```bash
qvm-run -p dev 'cat /home/user/dev/dom0/bootstrap/sync-from-dev' > ~/sync-from-dev
```

```bash
bash ~/sync-from-dev --all && rm ~/sync-from-dev
```

```bash
~/dom0/bootstrap/install
```

After that, `~/dom0/bootstrap/sync-from-dev` picks up the day's changes, and
`install` refreshes `/srv/user_salt`. To apply a formula, enable its top file,
then apply dom0 first (creates the qubes), the template next, and the AppVM
last:

```bash
sudo qubesctl top.enable backup
```

```bash
sudo qubesctl state.apply
```

```bash
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-backup state.apply
```

```bash
sudo qubesctl --skip-dom0 --targets=backup state.apply
```
