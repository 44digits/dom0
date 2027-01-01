# dom0

My QubesOS setup: admin scripts and config that run in dom0, and Salt states
that set up the templates and qubes.

The repo is edited in the `dev` qube (`/home/user/dev/dom0`) and copied into
dom0 at `~/dom0`.

## Layout

| Folder | Runs in | What it holds |
| --- | --- | --- |
| `bootstrap/` | dom0 | `sync-from-dev`, `sync-to-dev` (copy the repo between dev and dom0), `install`, `dom0-setup` (lets qubes connect to the backup and printer qubes, sets the split GPG policy, sets the copy and paste keys, sets which PCI devices sys-net and sys-usb get) |
| `dom0/bin/` | dom0 | `qube_*` utilities |
| `dom0/lib/` | dom0 | Functions sourced by the scripts in `dom0/bin`: `qubes_functions`, and `backup_access` (temporary ssh keys for `qube_backup` and `qube_restore`) |
| `wallpapers/` | dom0 | Desktop background images (gitignored until organized) |
| `salt/` | dom0 → VMs | Salt formulas; copied to `/srv/user_salt` by `bootstrap/install` |
| `salt/<formula>/files/` | VMs | Files that one formula installs |
| `salt/files/` | VMs | Files shared by several formulas; not a formula itself. The VM utilities are in `salt/files/bin/`, and each qube gets the ones in its `utils` list. Shared `.desktop` files go in `salt/files/applications/` |

Scripts in `dom0/bin` find `dom0/lib` relative to their own location, so they
work from PATH or through a symlink.

## Formulas

| Formula | Target | Status |
| --- | --- | --- |
| `backup` | dom0, fedora-43-xfce-backup, backup (`backup.top`) | Creates the backup qube: template with rclone, fuse3, sshd, nemo and git; installs the scripts in `salt/backup/files/bin` (`mount-backup` and others) into `~/bin` and creates the mount folders in `~/mount` |
| `localhub` | dom0, debian-13-xfce-ansible, ansible-ctl (`localhub.top`) | Creates the ansible-ctl qube for the localhub Ansible project: template packages, firewall, SSH key, Vault password, `~/bin/firstRun` setup script |
| `gis` | dom0, debian-13-xfce-gis, gis-desktop, gis-server (`gis.top`) | Creates the GIS template (QGIS, GDAL, Docker, PostgreSQL/PostGIS, Python 3, uv, gvim, nemo) and two qubes: gis-server runs PostgreSQL with a `gis` PostGIS database, gis-desktop reaches it at `localhost:5432` over qrexec; both get the shared `userconfig` setup. Replaces `dom0/bin/qube_make_gis` |
| `work` | dom0, debian-13-xfce-work, work, study (`work.top`) | Creates the work template (office, graphics, LaTeX and media tools; nemo actions; Claude Desktop from Anthropic's apt repo; a pinned WorkFlowy `.deb` and Workflowy MCP AppImage) and the work qube on it: green, 6 vCPUs, 6000 MB max memory, 40 GB private storage, network through sys-firewall. `study` is on the same template, with 10 GB |
| `dev` | dom0, debian-13-xfce-dev, dev (`dev.top`) | Creates the dev template (Docker, git, GitHub CLI, AWS CLI, uv, chromium, gvim, sqlite3; nemo actions; Claude Desktop and the `claude` CLI from Anthropic's apt repos) and the dev qube on it: yellow, 6 vCPUs, 12000 MB max memory, 20 GB private storage, network through sys-firewall. Docker images and volumes are kept across reboots |
| `trusted` | dom0, debian-13-xfce-trusted, email, files, fin, gpg (`trusted.top`) | Creates the trusted template, for sensitive qubes: gnucash, pass, otpclient, gocryptfs, split GPG, PDF tools, gvim and the nemo actions. Creates four qubes on it: `email` (blue, network through sys-firewall), `files` (blue, no network), `fin` and `gpg` (purple, no network), each with its own list of VM utilities |
| `disp` | dom0, fedora-43-xfce-disp, fedora-disp (`disp.top`) | Creates the Fedora template and the disposable template `fedora-disp` used for browsing: red, 2 vCPUs, 4000 MB max memory, network through sys-firewall. Firefox comes from `firefox`; `browserLaunch` is added with an app menu entry, and can start Firefox without extensions for banking. Also gets `next-role` and `printerConnect` |
| `firefox` | Templates (via `comms`, `dev`, `disp`, `media`, `vpn`, `work`) | Not a qube: Firefox defaults (privacy, no telemetry or AI features except translation, blank home page and tabs, Google search) and the uBlock Origin, Privacy Badger and Print Edit WE extensions. Makes Firefox the default browser in Debian templates. Works in Debian and Fedora |
| `firefox.clean` | Disposable templates (via `disp`) | Not a qube: installs the policies `browserLaunch` uses to start Firefox without extensions in a new disposable |
| `userconfig` | AppVMs (via every AppVM state except `disp` and `vpn-disp`) | Shared state, not a qube: the user setup every AppVM gets. Includes `dotfiles.vim` and `git`, and adds `alias rm='rm -i'` through a marked block in `~/.bashrc`. Include it from the AppVM state of each new qube |
| `dotfiles.vim` | AppVMs (via `userconfig`) | Shared state, not a qube: installs `~/.vimrc`, `~/.gvimrc`, vim-plug and the vim plugins fugitive, surround and latex-live-preview, each pinned to a commit in `_vimrc`. The plugins come from GitHub, so a qube without network, git or vim does not get them |
| `dotfiles.tmux` | AppVMs with tmux (not included anywhere yet) | Shared state, not a qube: installs `~/.tmux.conf`. `_screenrc` is kept in `salt/dotfiles/files/` but no state uses it yet |
| `git` | AppVMs (via `userconfig`); no effect without git | Shared state, not a qube: shows the git branch and changes in the bash prompt, through a marked block in `~/.bashrc` |
| `nemo` | Templates with nemo installed (via every formula except `disp`) | Adds the "Copy to VM" and "Move to VM" actions to nemo's right-click menu, makes list view the default and opens nemo with Ctrl+Alt+F in new qubes (a home that already has `~/.config/xfce4` keeps its own shortcut); not a qube of its own |
| `media` | dom0, debian-13-xfce-media, media, epub (`media.top`) | Creates the media template (Kodi, VLC, Calibre, a pinned FreeTube `.deb`) and two green qubes: `media`, with network and the names of machines on the home network, and `epub`, without network |
| `comms` | dom0, debian-13-xfce-comms, slack, zoom (`comms.top`) | Creates the template with Slack, from its apt repo, and a pinned Zoom `.deb`, and two orange qubes with network |
| `printer` | dom0, debian-13-xfce-printer, printer, scanner (`printer.top`) | Creates the template with CUPS, SANE, Brother's driver and the ScanSnap S300 firmware, and two orange qubes with network |
| `vpn` | dom0, fedora-43-xfce-vpn, sys-vpn, vpn-disp (`vpn.top`) | Creates `sys-vpn`, a net qube with WireGuard and a kill switch, and the disposable template `vpn-disp`, which reaches the network only through it |
| `windows` | dom0, debian-13-xfce-windows, windows-support (`windows.top`) | Creates `windows-support`, the net qube for Windows qubes, with a Samba share, Remmina and clipboard scripts |
| `macros/` | — | Not a formula: `dom0.jinja` (clone a template, create an AppVM), `vm.jinja` (install utilities, menu entries and pinned downloads) and `menu.jinja` |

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

Then let qubes connect to `backup` (port 22) and `printer` (port 631), which `qube_backup`,
`qube_restore` and `printerConnect` need. It adds the rules to
`/etc/qubes/policy.d/30-user-networking.policy`. It also writes the
[split GPG](#split-gpg) policy, sets the copy and paste keys, attaches the ethernet card to `sys-net` and two USB controllers to
`sys-usb`, and detaches the third USB controller, `dom0:01_00.0`, from `sys-usb`
so that dom0 keeps it. A qube that needs a change is restarted: shut down the
qubes that use `sys-net` first, and expect devices on `sys-usb` to stop briefly.

```bash
~/dom0/bootstrap/dom0-setup
```

After that, `~/dom0/bootstrap/sync-from-dev` picks up the day's changes, and
`install` refreshes `/srv/user_salt`. Run `dom0-setup` again only when it has
changed; it adds only the rules that are missing, removes
its older rules that allowed every port, and leaves `sys-net` and
`sys-usb` alone if their devices are already right.

The formulas clone the base templates `debian-13-xfce` and `fedora-43-xfce`,
so both must be installed first.

`sudo qubesctl state.apply` on its own applies the dom0 part of every enabled
formula, not only the one you are working on. The `--targets` commands touch
only the qubes they name.

### Create all templates and AppVMs

Back up and rename older qubes and templates with the same names first (see
[dev](#dev)). `comms`, `media`, `printer`, `trusted`, `vpn`, `windows` and `work` check
this: they fail without touching the older one. The other formulas do not: they
keep an older qube, with its data, and move it to their template.

Enable every formula, then create the templates and qubes from dom0:

```bash
sudo qubesctl top.enable backup
sudo qubesctl top.enable comms
sudo qubesctl top.enable dev
sudo qubesctl top.enable disp
sudo qubesctl top.enable gis
sudo qubesctl top.enable localhub
sudo qubesctl top.enable media
sudo qubesctl top.enable printer
sudo qubesctl top.enable trusted
sudo qubesctl top.enable vpn
sudo qubesctl top.enable windows
sudo qubesctl top.enable work
sudo qubesctl state.apply
```

Set up the templates and shut them down, so the AppVMs start with the result:

```bash
sudo qubesctl --skip-dom0 --targets=fedora-43-xfce-backup,debian-13-xfce-dev,fedora-43-xfce-disp,debian-13-xfce-gis,debian-13-xfce-ansible,debian-13-xfce-media,debian-13-xfce-comms,debian-13-xfce-printer,debian-13-xfce-trusted,fedora-43-xfce-vpn,debian-13-xfce-windows,debian-13-xfce-work state.apply
qvm-shutdown --wait fedora-43-xfce-backup debian-13-xfce-dev fedora-43-xfce-disp debian-13-xfce-gis debian-13-xfce-ansible debian-13-xfce-media debian-13-xfce-comms debian-13-xfce-printer debian-13-xfce-trusted fedora-43-xfce-vpn debian-13-xfce-windows debian-13-xfce-work
```

Set up the AppVMs:

```bash
sudo qubesctl --skip-dom0 --targets=backup,dev,fedora-disp,gis-desktop,gis-server,ansible-ctl,media,epub,slack,zoom,printer,scanner,email,files,fin,gpg,sys-vpn,vpn-disp,windows-support,work,study state.apply
```

Shut down `fedora-disp` and `vpn-disp`, so new disposables get the result:

```bash
qvm-shutdown --wait fedora-disp vpn-disp
```

Restart the GIS qubes and apply gis-server again to create its database:

```bash
qvm-shutdown --wait gis-desktop gis-server
sudo qubesctl --skip-dom0 --targets=gis-server state.apply
```

Then do the manual steps under [backup](#backup), [gis](#gis), [localhub](#localhub),
[vpn](#vpn) and [windows](#windows).

### Update all templates and AppVMs

Copy the latest formulas into dom0:

```bash
~/dom0/bootstrap/sync-from-dev --all
~/dom0/bootstrap/install
```

Apply them to dom0, the templates and the AppVMs:

```bash
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=fedora-43-xfce-backup,debian-13-xfce-dev,fedora-43-xfce-disp,debian-13-xfce-gis,debian-13-xfce-ansible,debian-13-xfce-media,debian-13-xfce-comms,debian-13-xfce-printer,debian-13-xfce-trusted,fedora-43-xfce-vpn,debian-13-xfce-windows,debian-13-xfce-work state.apply
sudo qubesctl --skip-dom0 --targets=backup,dev,fedora-disp,gis-desktop,gis-server,ansible-ctl,media,epub,slack,zoom,printer,scanner,email,files,fin,gpg,sys-vpn,vpn-disp,windows-support,work,study state.apply
```

The formulas install missing packages but do not upgrade installed ones. To
upgrade the packages, use the Qubes Update tool or:

```bash
sudo qubes-vm-update --targets=fedora-43-xfce-backup,debian-13-xfce-dev,fedora-43-xfce-disp,debian-13-xfce-gis,debian-13-xfce-ansible,debian-13-xfce-media,debian-13-xfce-comms,debian-13-xfce-printer,debian-13-xfce-trusted,fedora-43-xfce-vpn,debian-13-xfce-windows,debian-13-xfce-work
```

Restart running AppVMs, and shut down `fedora-disp`, to pick up template changes.

The **Update** steps below assume `sync-from-dev` and `install` have been run.

### backup

Template `fedora-43-xfce-backup`, AppVM `backup`.

**Create**

```bash
sudo qubesctl top.enable backup
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=fedora-43-xfce-backup state.apply
qvm-shutdown --wait fedora-43-xfce-backup
sudo qubesctl --skip-dom0 --targets=backup state.apply
```

By hand: set up the rclone remotes `BB01:` and `S3:` in
`~/.config/rclone/rclone.conf` in `backup`. They hold credentials, so salt does
not install them.

Then restore the qube's own home folder, in `backup`. Do this before the first
`back-sync`: it deletes files from the backup that are not in the qube.

```bash
~/bin/back-restore --dry-run
~/bin/back-restore
```

**Update**

```bash
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=fedora-43-xfce-backup state.apply
sudo qubesctl --skip-dom0 --targets=backup state.apply
sudo qubes-vm-update --targets=fedora-43-xfce-backup
```

### comms

Template `debian-13-xfce-comms`, AppVMs `slack` and `zoom`. Sign in by hand after the
first build.

**Create**

```bash
sudo qubesctl top.enable comms
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-comms state.apply
qvm-shutdown --wait debian-13-xfce-comms
sudo qubesctl --skip-dom0 --targets=slack,zoom state.apply
```

**Update:** the same commands without the first, then
`sudo qubes-vm-update --targets=debian-13-xfce-comms`.

Slack upgrades with the template. Zoom does not: change `zoom_version` and `zoom_sha256`
in `salt/comms/settings.jinja`, then apply the template again.

### dev

Template `debian-13-xfce-dev`, AppVM `dev`. The packages are listed in
`salt/dev/settings.jinja`. The AppVM gets the shared `userconfig` setup, and keeps
`/var/lib/docker` across reboots. The [app menu](#app-menus) has
terminal, Claude Desktop, Firefox and nemo.

**Create**

The formula builds a new template and an empty `dev`. The older qube and template
with these names must be renamed first: Salt keeps a qube or template that already
exists, so it would reuse the old template with all its packages.

This repo is in `dev`, so copy it into dom0 before renaming anything:

```bash
~/dom0/bootstrap/sync-from-dev --all
~/dom0/bootstrap/install
```

Shut down `dev` and its template, and rename both in Qube Manager, for example to
`dev-old` and `debian-13-xfce-dev-old`. Check that `dev-old` uses
`debian-13-xfce-dev-old`:

```bash
qvm-prefs dev-old template
```

Then build:

```bash
sudo qubesctl top.enable dev
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-dev state.apply
qvm-shutdown --wait debian-13-xfce-dev
sudo qubesctl --skip-dom0 --targets=dev state.apply
qvm-shutdown --wait dev
```

The last shutdown turns on the persistent Docker folder at the next start.

By hand: copy what you need from `dev-old` with `qvm-copy`; it arrives in
`~/QubesIncoming/dev-old` in `dev`. Put this repo back at `/home/user/dev/dom0`:
`sync-from-dev` and `sync-to-dev` use that path in the qube named `dev`. Hidden
files such as `~/.ssh`, `~/.gitconfig` and `~/.claude` have to be copied too. Then
sign in with `gh auth login`, and run `claude` once to sign in to the Claude CLI. Keep `dev-old` until everything is across.

**Update**

```bash
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-dev state.apply
sudo qubesctl --skip-dom0 --targets=dev state.apply
sudo qubes-vm-update --targets=debian-13-xfce-dev
```

GitHub CLI, Claude Desktop and the Claude CLI upgrade with the template. uv does not: to upgrade
it, run `sudo rm -rf /opt/uv` in the template and apply the template again.

### disp

Template `fedora-43-xfce-disp`, disposable template `fedora-disp`.

**Create**

If `fedora-disp` already exists, shut it down first: it is kept and moved to this
template.

```bash
sudo qubesctl top.enable disp
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=fedora-43-xfce-disp state.apply
qvm-shutdown --wait fedora-43-xfce-disp
sudo qubesctl --skip-dom0 --targets=fedora-disp state.apply
qvm-shutdown --wait fedora-disp
```

**Use**

Pick BrowserLaunch in the `fedora-disp` disposable menu: it asks for a search or
an address and opens it in Firefox in a new disposable. For banking, shopping
and other logins, set Extensions to `off`: Firefox then starts with an empty
profile and no extensions. This works only in a new disposable, before Firefox
has been started in it. The same dialog from dom0:

```bash
qvm-run --dispvm=fedora-disp browserLaunch
```

If BrowserLaunch is missing from the menu, start `fedora-disp` and refresh the
menu from dom0:

```bash
qvm-sync-appmenus fedora-disp
```

Run `next-role` in a disposable to open the next-role web app in Firefox. It
connects to port 8000 of the qube named in dom0's policy, so dom0 needs a
`qubes.ConnectTCP +8000` rule for `@default` with that qube as the target.

To print from a disposable, first run `printerConnect` in a terminal opened from the
menu of that disposable (`disp1234`). It connects to the `printer` qube until the disposable is closed. The list of VM
utilities is `utils` in `salt/disp/settings.jinja`.

Each new browsing disposable downloads the extensions from addons.mozilla.org,
so they appear a few seconds after Firefox opens.

**Update**

```bash
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=fedora-43-xfce-disp state.apply
sudo qubesctl --skip-dom0 --targets=fedora-disp state.apply
qvm-shutdown --wait fedora-disp
sudo qubes-vm-update --targets=fedora-43-xfce-disp
```

### firefox

`dev`, `disp` and `work` include it. To set up another template, such as the one
`study` uses, without a formula of its own:

```bash
sudo qubesctl --skip-dom0 --targets=<template> state.sls firefox saltenv=user
```

Then restart the qubes on it. The extensions and search engine are in
`salt/firefox/settings.jinja`, the other defaults in `salt/firefox/files`. Firefox
asks for a primary password the first time you save a login.

### gis

Template `debian-13-xfce-gis`, AppVMs `gis-desktop` and `gis-server`.

**Create**

The restart turns on
gis-server's persistent PostgreSQL folders, and the last apply creates the
database.

```bash
sudo qubesctl top.enable gis
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-gis state.apply
qvm-shutdown --wait debian-13-xfce-gis
sudo qubesctl --skip-dom0 --targets=gis-desktop,gis-server state.apply
qvm-shutdown --wait gis-desktop gis-server
sudo qubesctl --skip-dom0 --targets=gis-server state.apply
```

By hand: to reach the database from `gis-desktop`, copy the password from
`~/.config/gis/db-password` in `gis-server` into `~/.pgpass` in `gis-desktop`
(`chmod 600`), as `localhost:5432:gis:user:<password>`.

**Update**

```bash
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-gis state.apply
sudo qubesctl --skip-dom0 --targets=gis-desktop,gis-server state.apply
sudo qubes-vm-update --targets=debian-13-xfce-gis
```

uv is not a Debian package, so `qubes-vm-update` does not upgrade it. To upgrade
it, run `sudo rm -rf /opt/uv` in the template and apply the template again.

### localhub

Template `debian-13-xfce-ansible`, AppVM `ansible-ctl`.

**Create**

```bash
sudo qubesctl top.enable localhub
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-ansible state.apply
qvm-shutdown --wait debian-13-xfce-ansible
sudo qubesctl --skip-dom0 --targets=ansible-ctl state.apply
```

By hand: run `~/bin/firstRun` in `ansible-ctl`. It shows the Vault password to
save, brings in the localhub repo and copies the SSH key to the hosts.

**Update**

```bash
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-ansible state.apply
sudo qubesctl --skip-dom0 --targets=ansible-ctl state.apply
sudo qubes-vm-update --targets=debian-13-xfce-ansible
```

### media

Template `debian-13-xfce-media`, AppVMs `media` and `epub`. `hosts` in
`salt/media/settings.jinja` lists the machines on the home network that `media` knows by
name.

**Create**

```bash
sudo qubesctl top.enable media
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-media state.apply
qvm-shutdown --wait debian-13-xfce-media
sudo qubesctl --skip-dom0 --targets=media,epub state.apply
```

**Update:** the same commands without the first, then
`sudo qubes-vm-update --targets=debian-13-xfce-media`.

FreeTube does not upgrade with the template: change `freetube_version` and
`freetube_sha256`, then apply the template again. New versions are on
<https://freetubeapp.io/#download>.

### printer

Template `debian-13-xfce-printer`, AppVMs `printer` and `scanner`. The template state
downloads Brother's installer and answers its questions with
`salt/printer/files/install-brother.exp`, which accepts Brother's licence for you: read it
once first. The model and address are in `salt/printer/settings.jinja`.

**Create**

```bash
sudo qubesctl top.enable printer
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-printer state.apply
qvm-shutdown --wait debian-13-xfce-printer
sudo qubesctl --skip-dom0 --targets=printer,scanner state.apply
```

**Update:** the same commands without the first, then
`sudo qubes-vm-update --targets=debian-13-xfce-printer`.

Other qubes print through [`printerConnect`](#work), once `dom0-setup` has added its rule.
In `scanner`, start `scanBro` in `~/scans` for the Brother. For the ScanSnap S300, attach it
to `scanner` with the devices icon in dom0, then use `xsane` or `scanimage`.

If the driver fails, its log is `/var/cache/brother-driver/install.log` in the template.

### App menus

`menu` in each formula's `settings.jinja` (`desktop_menu` and `server_menu` in `gis`) is
the qube's whole app menu: applying the formula in dom0 replaces what is there, also entries added in the
qube's Settings. nemo is added by itself when the template installs it
(`salt/macros/menu.jinja`), and Qubes always adds the qube's Settings.

### trusted

Template `debian-13-xfce-trusted`, AppVMs `email`, `files`, `fin` and `gpg`. The packages
are listed in `salt/trusted/settings.jinja`. All four qubes get the shared
`userconfig` setup, this [app menu](#app-menus) and these utilities in
`/usr/local/bin`:

| Qube | Network | App menu | Utilities |
| --- | --- | --- | --- |
| `email` | sys-firewall | terminal, Thunderbird, nemo | `appendPDF`, `doublePDF`, `img2pdf` |
| `files` | none | terminal, nemo | `appendPDF`, `doublePDF`, `img2pdf` |
| `fin` | none | terminal, GnuCash, nemo | `appendPDF`, `doublePDF`, `img2pdf`, `openVault`, `setCardinfo`, `getCardinfo`, `randomChars.py` |
| `gpg` | none | terminal, OTPClient, nemo | `appendPDF`, `doublePDF`, `img2pdf` |

Change any of this in `salt/trusted/settings.jinja`.

#### Links in email

A web link clicked in `email` opens in Firefox in a new `fedora-disp` disposable, not
in `email` (`links_in_disposable` and `default_dispvm`). Attachments are not
affected. `fedora-disp` has to exist first: apply [disp](#disp) before `trusted`, or
both together.

To test it, run this in `email`:

```bash
xdg-open https://example.com
```

If Thunderbird still opens a link in `email`, look for a saved choice for `https` in
its settings, under General, Files & Attachments.

#### pass in fin

`fin` keeps its `pass` store in the gocryptfs vault, in `~/vault/password-store`
(`pass_store`). Open the vault with `openVault` before using `pass`, `pass init` above all: with the
vault closed, `pass init` puts the store in the plain folder, and the vault then does
not open until that is removed. Open a new terminal after applying the state, so the
setting is loaded.

Vim does not use `~/.viminfo` in `fin` (`vim_viminfo`), because it would save text
copied from encrypted files there. The formula does not delete an existing
`~/.viminfo`, but `openVault` deletes it every time it exits.

#### Split GPG

`gpg` holds the private keys, and other qubes use them through
[split GPG](https://www.qubes-os.org/doc/split-gpg/) without seeing them.
`dom0-setup` writes the policy, `/etc/qubes/policy.d/30-user-gpg.policy`: any qube
can ask, only `gpg` can answer, and dom0 asks you each time. `gpg` then asks too,
and remembers a yes for 3 hours per qube (`gpg_autoaccept`).

By hand: create or import the keys in `gpg`. The formula does not touch them.

To use the keys from a qube whose template has `qubes-gpg-split`, such as `dev`, run
this in it and restart it:

```bash
echo gpg | sudo tee /rw/config/gpg-split-domain
```

Then test it there; it should list the keys in `gpg`:

```bash
qubes-gpg-client-wrapper -K
```

For signed git commits there:

```bash
git config --global gpg.program qubes-gpg-client-wrapper
```

**Create**

If `email`, `fin` or `gpg` already exists, back it up and shut it down first: it is
kept, with its data, and moved to this template. Its `~/.vimrc` and `~/.gvimrc`
are replaced.

```bash
sudo qubesctl top.enable trusted
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-trusted state.apply
qvm-shutdown --wait debian-13-xfce-trusted
sudo qubesctl --skip-dom0 --targets=email,files,fin,gpg state.apply
```

To move another existing qube to the template, shut the qube down, then in dom0:

```bash
qvm-prefs <qube> template debian-13-xfce-trusted
```

**Update**

```bash
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-trusted state.apply
sudo qubesctl --skip-dom0 --targets=email,files,fin,gpg state.apply
sudo qubes-vm-update --targets=debian-13-xfce-trusted
```

### vpn

Template `fedora-43-xfce-vpn`, net qube `sys-vpn`, disposable template `vpn-disp`.

**Create**

```bash
sudo qubesctl top.enable vpn
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=fedora-43-xfce-vpn state.apply
qvm-shutdown --wait fedora-43-xfce-vpn
sudo qubesctl --skip-dom0 --targets=sys-vpn,vpn-disp state.apply
qvm-shutdown --wait vpn-disp
```

**Update:** the same commands without the first, then
`sudo qubes-vm-update --targets=fedora-43-xfce-vpn`.

The first time, the `sys-vpn` state ends with an error that there is no WireGuard config.
Put one there for each country, as root, mode 600, in `/rw/config/vpn/`, such as
`bulgaria.conf`, and apply `sys-vpn` again. Each becomes a connection with the name of its
file (15 characters at most). They do not start by themselves: pick one from the network
icon of `sys-vpn`.

Two things keep traffic from going around the VPN. Salt sets the first: `sys-vpn` drops
whatever its qubes send outside the tunnel. Set the second by hand in dom0, so that
`sys-vpn` itself can only reach the VPN server, with the address from `Endpoint` in the
config:

```bash
qvm-firewall sys-vpn reset
qvm-firewall sys-vpn add accept dsthost=<endpoint address>
qvm-firewall sys-vpn del --rule-no 0
```

Test it in a disposable on `vpn-disp`: run `vpnStart` in a terminal, which opens Firefox,
nemo and deluge. The page in Firefox must show the VPN's address, and with the VPN disconnected nothing may load.

### windows

Template `debian-13-xfce-windows`, AppVM `windows-support`: the net qube of the Windows
qubes. Its Samba share, `windows`, is the folder `~/windows`.

**Create**

```bash
sudo qubesctl top.enable windows
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-windows state.apply
qvm-shutdown --wait debian-13-xfce-windows
sudo qubesctl --skip-dom0 --targets=windows-support state.apply
```

**Update:** the same commands without the first, then
`sudo qubes-vm-update --targets=debian-13-xfce-windows`.

By hand, after the first build: restart `windows-support`, then set the share's password in
it. A password set before the restart is lost.

```bash
sudo smbpasswd -a user
```

For each Windows qube:

1. In dom0, set its net qube: `qvm-prefs <windows qube> netvm windows-support`
2. In Windows, run `Set-QubesNetwork.ps1` with the addresses of both qubes. It is in the
   share's `setup` folder, which Windows can read but not change.

Text goes through `copypaste.txt` in the share: Clip to Windows and Clip from Windows in the
app menu copy between it and the clipboard of `windows-support`. Treat files that come out of
the share as untrusted.

### work

Template `debian-13-xfce-work`, AppVM `work`. The AppVM gets the git prompt and
the VM utilities `appendPDF`, `doublePDF`, `img2pdf` and `printerConnect` in
`/usr/local/bin`; the list is `utils` in `salt/work/settings.jinja`.
`startUp`, also there, starts Claude Desktop, WorkFlowy and Workflowy MCP.
The [app menu](#app-menus) has Start Work Apps (`startUp`), terminal, Firefox, Claude
Desktop, Connect Printer (`printerConnect`) and nemo.

`study` is a second AppVM on this template, for browsing and Remmina: terminal, Firefox,
Remmina and nemo in its menu, and the three PDF utilities.

**Create**

An older `work` or `study` on another template is not touched: back it up and rename it
first.

```bash
sudo qubesctl top.enable work
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-work state.apply
qvm-shutdown --wait debian-13-xfce-work
sudo qubesctl --skip-dom0 --targets=work,study state.apply
```

**Update**

```bash
sudo qubesctl state.apply
sudo qubesctl --skip-dom0 --targets=debian-13-xfce-work state.apply
sudo qubesctl --skip-dom0 --targets=work,study state.apply
sudo qubes-vm-update --targets=debian-13-xfce-work
```

Claude Desktop upgrades with the template. WorkFlowy and Workflowy MCP do
not: change `workflowy_version` and `workflowy_sha256`, or
`workflowy_mcp_version` and `workflowy_mcp_sha256`, in
`salt/work/settings.jinja`, then apply the template again.

Taking a package out of `packages` in that file does not uninstall it from an
existing template: remove it there with `apt-get remove` as well.
