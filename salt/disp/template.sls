# disp.template — runs in the template (fedora-43-xfce-disp).
#
# Installs Firefox with its defaults and extensions (see firefox), zenity
# for the dialogs of browserLaunch, and cups-client for printerConnect (see
# disp.appvm), which would otherwise install it again in every disposable.

include:
  - firefox

disp-packages:
  pkg.installed:
    - pkgs:
      - cups-client
      - zenity
