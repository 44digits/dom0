{% from 'dev/settings.jinja' import dev %}
{% set uv_url = 'https://github.com/astral-sh/uv/releases/'
              ~ ('download/' ~ dev.uv_version if dev.uv_version else 'latest/download')
              ~ '/uv-x86_64-unknown-linux-gnu.tar.gz' %}
# dev.template — runs in the template (debian-13-xfce-dev).
#
# Installs the development packages (dev.packages), Docker, GitHub CLI, Claude
# Desktop, the Claude Code CLI and uv, nemo's Copy/Move to VM actions, and
# Firefox with its defaults and extensions.

include:
  - firefox
  - nemo

dev-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in dev.packages %}
      - {{ pkg }}
{%- endfor %}

# The docker group lives in the template's /etc/group, so the AppVM inherits it.
dev-docker-group:
  group.present:
    - name: docker
    - addusers:
      - {{ dev.user }}
    - require:
      - pkg: dev-packages

dev-docker:
  service.enabled:
    - name: docker
    - require:
      - pkg: dev-packages

# GitHub CLI, from GitHub's apt repository; it updates with the template. The
# keyring is a copy of https://cli.github.com/packages/githubcli-archive-keyring.gpg
# If GitHub changes its key, replace the copy in dev/files. Key fingerprints:
#   2C61 0620 1985 B60E 6C7A C873 23F3 D4EA 7571 6059 (expired 2026-09-05)
#   7F38 BBB5 9D06 4DBC B3D8 4D72 5612 B364 6231 3325
/etc/apt/keyrings/githubcli-archive-keyring.gpg:
  file.managed:
    - source: salt://dev/files/githubcli-archive-keyring.gpg
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True

/etc/apt/sources.list.d/github-cli.list:
  file.managed:
    - contents: deb [arch=amd64 signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main
    - user: root
    - group: root
    - mode: '0644'
    - require:
      - file: /etc/apt/keyrings/githubcli-archive-keyring.gpg

gh:
  pkg.installed:
    - refresh: True
    - require:
      - file: /etc/apt/sources.list.d/github-cli.list

# Claude Desktop, from Anthropic's apt repository; it updates with the
# template. The key and source entry are the ones the work formula uses (see
# work/template.sls), and are only put in place if missing: once installed,
# the package keeps both up to date.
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

# Claude Code, the claude command, from the stable channel of Anthropic's apt
# repository (about a week behind the latest release); it updates with the
# template. It is signed with the same key as Claude Desktop. Setup steps:
# https://code.claude.com/docs/en/setup#install-with-linux-package-managers
/etc/apt/keyrings/claude-code.asc:
  file.managed:
    - source: salt://work/files/claude-desktop-archive-keyring.asc
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True

/etc/apt/sources.list.d/claude-code.list:
  file.managed:
    - contents: deb [arch=amd64 signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/stable stable main
    - user: root
    - group: root
    - mode: '0644'
    - require:
      - file: /etc/apt/keyrings/claude-code.asc

claude-code:
  pkg.installed:
    - refresh: True
    - require:
      - file: /etc/apt/sources.list.d/claude-code.list

# uv is not packaged in Debian 13: fetch the release binary through the Qubes
# updates proxy, check it against the published sha256 and put it in /opt/uv.
# It goes in /usr (not /usr/local), which the AppVM inherits from the template.
# To upgrade: sudo rm -rf /opt/uv in the template, then apply again.
dev-uv:
  cmd.run:
    - shell: /bin/bash
    - name: |
        set -euo pipefail
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        tarball=uv-x86_64-unknown-linux-gnu.tar.gz
        curl -fsSL --proxy {{ dev.updates_proxy }} -o "$tmp/$tarball" '{{ uv_url }}'
        curl -fsSL --proxy {{ dev.updates_proxy }} -o "$tmp/$tarball.sha256" '{{ uv_url }}.sha256'
        echo "$(cut -d' ' -f1 "$tmp/$tarball.sha256")  $tmp/$tarball" | sha256sum -c --quiet -
        mkdir -p /opt/uv
        tar -xzf "$tmp/$tarball" -C /opt/uv --strip-components=1 --no-same-owner
    - creates: /opt/uv/uv
    - require:
      - pkg: dev-packages

{% for bin in ['uv', 'uvx'] %}
/usr/bin/{{ bin }}:
  file.symlink:
    - target: /opt/uv/{{ bin }}
    - require:
      - cmd: dev-uv
{% endfor %}
