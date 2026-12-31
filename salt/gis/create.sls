{% from 'gis/settings.jinja' import gis %}
{% from 'macros/menu.jinja' import menu_items %}
# gis.create — runs in dom0.
#
# Clones the GIS template and creates two AppVMs on it:
#   gis-desktop  QGIS; localhost:{{ gis.pg_port }} reaches the database in gis-server;
#   gis-server   PostgreSQL/PostGIS (gis-postgres service flag)
# then sets their app menus, grows their private volumes and allows gis-desktop to reach
# gis-server's PostgreSQL port over qrexec.

{{ gis.template }}:
  qvm.clone:
    - source: {{ gis.base_template }}

{% for role in ['desktop', 'server'] %}
{% set vm = gis[role] %}
{{ vm }}:
  qvm.vm:
    - present:
      - template: {{ gis.template }}
      - label: {{ gis.label }}
    - prefs:
      - template: {{ gis.template }}
      - label: {{ gis.label }}
      - netvm: {{ gis.netvm }}
      - memory: {{ gis[role ~ '_memory'] }}
      - maxmem: {{ gis[role ~ '_maxmem'] }}
      - vcpus: {{ gis[role ~ '_vcpus'] }}
      - qrexec_timeout: {{ gis.qrexec_timeout }}
    - service:
      - enable:
        - {{ 'gis-pg-forward' if role == 'desktop' else 'gis-postgres' }}
    - features:
      - set:
        - menu-items: {{ menu_items(gis[role ~ '_menu'], gis.packages) }}
    - require:
      - qvm: {{ gis.template }}

# Grow only: qvm-volume cannot shrink, and a bigger volume is left alone.
{{ vm }}-private-size:
  cmd.run:
    - name: qvm-volume extend {{ vm }}:private {{ gis[role ~ '_private_size'] }}
    - unless: test "$(qvm-volume info {{ vm }}:private size)" -ge {{ gis[role ~ '_private_size'] }}
    - require:
      - qvm: {{ vm }}

# App menu entries live in the dom0 user's home, so qvm-appmenus runs as each
# member of the qubes group. Apps the template does not have yet are skipped;
# Qubes adds them when the template state installs them.
{{ vm }}-appmenus:
  cmd.run:
    - name: |
        for u in $(getent group qubes | cut -d: -f4 | tr , ' '); do
          runuser -u "$u" -- qvm-appmenus --update --force {{ vm }}
        done
    - onchanges:
      - qvm: {{ vm }}
{% endfor %}

# gis-desktop -> gis-server, PostgreSQL port only (used by gis-pg-forward).
/etc/qubes/policy.d/30-gis.policy:
  file.managed:
    - mode: '0644'
    - contents: |
        # Managed by salt (gis.create)
        qubes.ConnectTCP  +{{ gis.pg_port }}  {{ gis.desktop }}  {{ gis.server }}  allow
