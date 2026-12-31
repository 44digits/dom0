{% from 'localhub/settings.jinja' import localhub %}
{% from 'macros/menu.jinja' import menu_items %}
# localhub.create — runs in dom0.
#
# Clones the template and creates the ansible-ctl AppVM that holds the
# localhub Ansible repo, its SSH key, the Vault password and pulled backups.
# Then sets its app menu, grows its private volume and limits its network to the LAN, DNS and
# the hosts in allowed_hosts.

{{ localhub.template }}:
  qvm.clone:
    - source: {{ localhub.base_template }}

{{ localhub.appvm }}:
  qvm.vm:
    - present:
      - template: {{ localhub.template }}
      - label: {{ localhub.label }}
    - prefs:
      - template: {{ localhub.template }}
      - label: {{ localhub.label }}
      - netvm: {{ localhub.netvm }}
      - memory: {{ localhub.memory }}
      - maxmem: {{ localhub.maxmem }}
      - vcpus: {{ localhub.vcpus }}
      - qrexec_timeout: {{ localhub.qrexec_timeout }}
    - features:
      - set:
        - menu-items: {{ menu_items(localhub.menu, localhub.packages) }}
    - require:
      - qvm: {{ localhub.template }}

# Grow only: qvm-volume cannot shrink, and a bigger volume is left alone.
{{ localhub.appvm }}-private-size:
  cmd.run:
    - name: qvm-volume extend {{ localhub.appvm }}:private {{ localhub.private_size }}
    - unless: test "$(qvm-volume info {{ localhub.appvm }}:private size)" -ge {{ localhub.private_size }}
    - require:
      - qvm: {{ localhub.appvm }}

# App menu entries live in the dom0 user's home, so qvm-appmenus runs as each
# member of the qubes group. Apps the template does not have yet are skipped;
# Qubes adds them when the template state installs them.
{{ localhub.appvm }}-appmenus:
  cmd.run:
    - name: |
        for u in $(getent group qubes | cut -d: -f4 | tr , ' '); do
          runuser -u "$u" -- qvm-appmenus --update --force {{ localhub.appvm }}
        done
    - onchanges:
      - qvm: {{ localhub.appvm }}

# Firewall: DNS, the LAN and allowed_hosts; everything else dropped.
# Rules are rewritten only when the current list differs. Host names are
# resolved when the rules load, so a changed IP needs a re-apply or restart.
{% set rules = ['action=accept specialtarget=dns',
                'action=accept dsthost=' ~ localhub.lan_cidr] %}
{% for host in localhub.allowed_hosts %}
{% do rules.append('action=accept dsthost=' ~ host) %}
{% endfor %}
{% do rules.append('action=drop') %}
{{ localhub.appvm }}-firewall:
  cmd.run:
    - name: |
        set -e
        vm={{ localhub.appvm }}
        qvm-firewall "$vm" reset
{%- for rule in rules %}
        qvm-firewall "$vm" add {{ rule }}
{%- endfor %}
        qvm-firewall "$vm" del --rule-no 0
    - unless: |
        test "$(qvm-firewall {{ localhub.appvm }} list --raw)" = "$(printf '%s\n' {% for rule in rules %}'{{ rule }}' {% endfor %})"
    - require:
      - qvm: {{ localhub.appvm }}
