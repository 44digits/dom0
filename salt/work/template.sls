{% from 'work/settings.jinja' import work %}
# work.template — runs in the template (debian-13-xfce-work).
#
# Installs desktop, office, graphics and LaTeX packages (work.packages, based
# on qube_admin's [plus] list), nemo's Copy/Move to VM actions, Firefox with
# its defaults and extensions, Claude Desktop, WorkFlowy and Workflowy MCP.

include:
  - firefox
  - nemo

work-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in work.packages %}
      - {{ pkg }}
{%- endfor %}

# Claude Desktop, from Anthropic's apt repository; it updates with the
# template. The key and source entry are copies of the ones the package
# writes, and are only put in place if missing: once installed, the package
# keeps both up to date. Key fingerprint:
#   31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE
/usr/share/keyrings/claude-desktop-archive-keyring.asc:
  file.managed:
    - source: salt://work/files/claude-desktop-archive-keyring.asc
    - user: root
    - group: root
    - mode: '0644'
    - replace: False

/etc/apt/sources.list.d/claude-desktop.list:
  file.managed:
    - source: salt://work/files/claude-desktop.list
    - user: root
    - group: root
    - mode: '0644'
    - replace: False
    - require:
      - file: /usr/share/keyrings/claude-desktop-archive-keyring.asc

claude-desktop:
  pkg.installed:
    - refresh: True
    - require:
      - file: /etc/apt/sources.list.d/claude-desktop.list

# WorkFlowy has no apt repository: fetch the pinned .deb through the Qubes
# updates proxy, check its sha256 and install it. It does not update with the
# template; to upgrade, change workflowy_version and workflowy_sha256 in
# work/settings.jinja and apply again.
#
# The package's install script ends by loading an AppArmor profile, which
# fails in the template ("Profile already exists") and leaves the package half
# configured. The profile only grants user namespaces, which Debian does not
# restrict, so a stand-in apparmor_status, used for this install only, makes
# the script skip that part.
work-workflowy:
  cmd.run:
    - shell: /bin/bash
    - name: |
        set -euo pipefail
        tmp=$(mktemp -d -p /var/tmp)
        trap 'rm -rf "$tmp"' EXIT
        curl -fsSL --proxy {{ work.updates_proxy }} -o "$tmp/workflowy.deb" \
            'https://github.com/workflowy/desktop/releases/download/v{{ work.workflowy_version }}/WorkFlowy-amd64.deb'
        echo "{{ work.workflowy_sha256 }}  $tmp/workflowy.deb" | sha256sum -c --quiet -
        mkdir "$tmp/bin"
        printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/apparmor_status"
        chmod 755 "$tmp/bin/apparmor_status"
        DEBIAN_FRONTEND=noninteractive apt-get install -y \
            -o DPkg::Path="$tmp/bin:/usr/sbin:/usr/bin:/sbin:/bin" "$tmp/workflowy.deb"
    - unless: test "$(dpkg-query -W -f '${db:Status-Abbrev}${Version}' workflowy)" = 'ii {{ work.workflowy_version }}'
    - require:
      - pkg: work-packages

# Workflowy MCP is released only as an AppImage: fetch the pinned version the
# same way and put it in /opt, with a workflowy-mcp command and a menu entry.
# The path has no version in it, so it stays the same after an upgrade. To
# upgrade, change workflowy_mcp_version and workflowy_mcp_sha256 in
# work/settings.jinja and apply again.
work-workflowy-mcp:
  cmd.run:
    - shell: /bin/bash
    - name: |
        set -euo pipefail
        mkdir -p /opt/workflowy-mcp
        tmp=$(mktemp -p /opt/workflowy-mcp)
        trap 'rm -f "$tmp"' EXIT
        curl -fsSL --proxy {{ work.updates_proxy }} -o "$tmp" \
            'https://github.com/rodolfo-terriquez/workflowy-local-mcp/releases/download/v{{ work.workflowy_mcp_version }}/Workflowy.MCP_{{ work.workflowy_mcp_version }}_amd64.AppImage'
        echo "{{ work.workflowy_mcp_sha256 }}  $tmp" | sha256sum -c --quiet -
        chmod 755 "$tmp"
        mv -f "$tmp" /opt/workflowy-mcp/workflowy-mcp.AppImage
    - unless: echo '{{ work.workflowy_mcp_sha256 }}  /opt/workflowy-mcp/workflowy-mcp.AppImage' | sha256sum -c --status -
    - require:
      - pkg: work-packages

# AppImages mount themselves with fusermount3.
work-workflowy-mcp-fuse:
  pkg.installed:
    - name: fuse3

/usr/bin/workflowy-mcp:
  file.symlink:
    - target: /opt/workflowy-mcp/workflowy-mcp.AppImage
    - require:
      - cmd: work-workflowy-mcp

/usr/share/icons/hicolor/128x128/apps/workflowy-mcp.png:
  file.managed:
    - source: salt://work/files/workflowy-mcp.png
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True

/usr/share/applications/workflowy-mcp.desktop:
  file.managed:
    - source: salt://work/files/workflowy-mcp.desktop
    - user: root
    - group: root
    - mode: '0644'
    - require:
      - file: /usr/bin/workflowy-mcp
