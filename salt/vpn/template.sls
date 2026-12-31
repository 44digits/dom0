{% from 'vpn/settings.jinja' import vpn %}
# vpn.template — runs in the template (fedora-43-xfce-vpn).
#
# Installs WireGuard's tools, the browsing and download apps (vpn.packages), nemo's
# Copy/Move to VM actions, and Firefox with its defaults and extensions.

include:
  - firefox
  - nemo

vpn-packages:
  pkg.installed:
    - pkgs:
{%- for pkg in vpn.packages %}
      - {{ pkg }}
{%- endfor %}
