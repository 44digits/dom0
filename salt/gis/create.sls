{% from 'gis/settings.jinja' import gis %}
# gis.create — runs in dom0.
#
# Clones the GIS template and creates two AppVMs on it:
#   gis-desktop  QGIS; localhost:{{ gis.pg_port }} reaches the database in gis-server;
#                app menu: the template's defaults plus desktop_menu
#   gis-server   PostgreSQL/PostGIS (gis-postgres service flag)
# then grows their private volumes and allows gis-desktop to reach
# gis-server's PostgreSQL port over qrexec.

{#
  menu-items replaces the whole menu, so start from the template's own
  default-menu-items (Firefox, terminal, ...) and add desktop_menu. On a first
  build the template does not exist yet when this renders; the second dom0
  apply listed in gis.top fills in its defaults.
#}
{% set feature = salt['cmd.run_all']('qvm-features ' ~ gis.template ~ ' default-menu-items',
                                     python_shell=False, ignore_retcode=True) %}
{% set menu = [] %}
{% for item in (feature.stdout.split() if feature.retcode == 0 else []) + gis.desktop_menu %}
{%   if item not in menu %}{% do menu.append(item) %}{% endif %}
{% endfor %}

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
{%- if role == 'desktop' %}
    - features:
      - set:
        - menu-items: {{ menu | join(' ') }}
{%- endif %}
    - require:
      - qvm: {{ gis.template }}

# Grow only: qvm-volume cannot shrink, and a bigger volume is left alone.
{{ vm }}-private-size:
  cmd.run:
    - name: qvm-volume extend {{ vm }}:private {{ gis[role ~ '_private_size'] }}
    - unless: test "$(qvm-volume info {{ vm }}:private size)" -ge {{ gis[role ~ '_private_size'] }}
    - require:
      - qvm: {{ vm }}
{% endfor %}

# gis-desktop -> gis-server, PostgreSQL port only (used by gis-pg-forward).
/etc/qubes/policy.d/30-gis.policy:
  file.managed:
    - mode: '0644'
    - contents: |
        # Managed by salt (gis.create)
        qubes.ConnectTCP  +{{ gis.pg_port }}  {{ gis.desktop }}  {{ gis.server }}  allow

# App menu entries live in the dom0 user's home, so qvm-appmenus runs as each
# member of the qubes group. dom0 only knows the template's apps once the
# template state has run: on a first build, run state.apply again after it.
{{ gis.desktop }}-appmenus:
  cmd.run:
    - name: |
        for u in $(getent group qubes | cut -d: -f4 | tr , ' '); do
          runuser -u "$u" -- qvm-appmenus --update --force {{ gis.desktop }}
        done
    - onchanges:
      - qvm: {{ gis.desktop }}
