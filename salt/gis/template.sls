{% from 'gis/settings.jinja' import gis %}
{% set uv_url = 'https://github.com/astral-sh/uv/releases/'
              ~ ('download/' ~ gis.uv_version if gis.uv_version else 'latest/download')
              ~ '/uv-x86_64-unknown-linux-gnu.tar.gz' %}
# gis.template — runs in the template (debian-13-xfce-gis).
#
# QGIS, GDAL, Docker, PostgreSQL + PostGIS, Python 3, uv, gvim and nemo (with
# the Copy/Move to VM actions).
#
# Both AppVMs share this template, so services that only one of them should
# run are gated on a Qubes service flag (set by gis.create in dom0):
#   gis-postgres    PostgreSQL starts only in gis-server
#   gis-pg-forward  localhost:{{ gis.pg_port }} in gis-desktop is forwarded to gis-server
#                   over qrexec (qubes.ConnectTCP), no firewall rules needed

include:
  - nemo

gis-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in gis.packages %}
      - {{ pkg }}
{%- endfor %}

# The docker group lives in the template's /etc/group, so AppVMs inherit it.
gis-docker-group:
  group.present:
    - name: docker
    - addusers:
      - {{ gis.user }}
    - require:
      - pkg: gis-packages

gis-docker:
  service.enabled:
    - name: docker
    - require:
      - pkg: gis-packages

# PostgreSQL runs only where the gis-postgres Qubes service is on.
/etc/systemd/system/postgresql@.service.d/qubes-service.conf:
  file.managed:
    - makedirs: True
    - mode: '0644'
    - contents: |
        # Managed by salt (gis.template): start only in qubes with
        # qvm-service <qube> gis-postgres on
        [Unit]
        ConditionPathExists=/var/run/qubes-service/gis-postgres
    - require:
      - pkg: gis-packages

/etc/systemd/system/gis-pg-forward.socket:
  file.managed:
    - source: salt://gis/files/gis-pg-forward.socket
    - template: jinja
    - context:
        server: {{ gis.server }}
        pg_port: {{ gis.pg_port }}
    - mode: '0644'

/etc/systemd/system/gis-pg-forward@.service:
  file.managed:
    - source: salt://gis/files/gis-pg-forward@.service
    - template: jinja
    - context:
        server: {{ gis.server }}
        pg_port: {{ gis.pg_port }}
    - mode: '0644'

gis-systemd-reload:
  cmd.run:
    - name: systemctl daemon-reload
    - onchanges:
      - file: /etc/systemd/system/postgresql@.service.d/qubes-service.conf
      - file: /etc/systemd/system/gis-pg-forward.socket
      - file: /etc/systemd/system/gis-pg-forward@.service

gis-pg-forward:
  service.enabled:
    - name: gis-pg-forward.socket
    - require:
      - cmd: gis-systemd-reload

# uv is not packaged in Debian 13: fetch the release binary through the Qubes
# updates proxy, check it against the published sha256 and put it in /opt/uv.
# It goes in /usr (not /usr/local), which AppVMs inherit from the template.
# To upgrade: sudo rm -rf /opt/uv in the template, then apply again.
gis-uv:
  cmd.run:
    - shell: /bin/bash
    - name: |
        set -euo pipefail
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        tarball=uv-x86_64-unknown-linux-gnu.tar.gz
        curl -fsSL --proxy {{ gis.updates_proxy }} -o "$tmp/$tarball" '{{ uv_url }}'
        curl -fsSL --proxy {{ gis.updates_proxy }} -o "$tmp/$tarball.sha256" '{{ uv_url }}.sha256'
        echo "$(cut -d' ' -f1 "$tmp/$tarball.sha256")  $tmp/$tarball" | sha256sum -c --quiet -
        mkdir -p /opt/uv
        tar -xzf "$tmp/$tarball" -C /opt/uv --strip-components=1 --no-same-owner
    - creates: /opt/uv/uv
    - require:
      - pkg: gis-packages

{% for bin in ['uv', 'uvx'] %}
/usr/bin/{{ bin }}:
  file.symlink:
    - target: /opt/uv/{{ bin }}
    - require:
      - cmd: gis-uv
{% endfor %}
