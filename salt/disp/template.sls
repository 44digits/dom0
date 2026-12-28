# disp.template — runs in the template (fedora-43-xfce-disp).
#
# Installs Firefox with its defaults and extensions (see firefox), and zenity
# for the dialogs of browserLaunch (see disp.appvm).

include:
  - firefox

disp-packages:
  pkg.installed:
    - pkgs:
      - zenity
