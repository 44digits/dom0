# disp.appvm — runs in the disposable template (fedora-disp).
#
# Installs browserLaunch, with its app menu entry. It asks for a search or an
# address and opens it in Firefox, with or without extensions; firefox.clean
# installs the policies it needs for that. /usr/local is persistent here and every disposable inherits it.
# Everything in this qube's home folder is copied into every disposable: do
# not browse in it.

include:
  - firefox.clean

/usr/local/bin/browserLaunch:
  file.managed:
    - source: salt://utils/files/bin/browserLaunch
    - user: root
    - group: root
    - mode: '0755'

/usr/local/share/applications/browserLaunch.desktop:
  file.managed:
    - source: salt://utils/files/applications/browserLaunch.desktop
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True
    - require:
      - file: /usr/local/bin/browserLaunch

# Tell dom0 about the menu entry. Templates do this after installing packages;
# an AppVM has to ask. disp.create puts the entry in the qube's app menu.
disp-sync-appmenus:
  cmd.run:
    - name: /usr/lib/qubes/qrexec-client-vm dom0 qubes.SyncAppMenus /etc/qubes-rpc/qubes.GetAppmenus
    - onchanges:
      - file: /usr/local/share/applications/browserLaunch.desktop
