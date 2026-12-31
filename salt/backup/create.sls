{% from 'backup/settings.jinja' import backup %}
{% from 'macros/menu.jinja' import menu_items %}
# backup.create — runs in dom0.
#
# Clones the template and creates the backup AppVM used by dom0/bin/qube_backup
# and qube_dom0backup, then grows its private volume, which holds the rclone
# VFS cache (up to 6G, plus 1G free, plus the largest changed qube). Also sets
# the qube's app menu to backup.menu.

{{ backup.template }}:
  qvm.clone:
    - source: {{ backup.base_template }}

{{ backup.appvm }}:
  qvm.vm:
    - present:
      - template: {{ backup.template }}
      - label: {{ backup.label }}
    - prefs:
      - template: {{ backup.template }}
      - label: {{ backup.label }}
      - netvm: {{ backup.netvm }}
      - memory: {{ backup.memory }}
      - maxmem: {{ backup.maxmem }}
      - vcpus: {{ backup.vcpus }}
      - qrexec_timeout: {{ backup.qrexec_timeout }}
    - features:
      - set:
        - menu-items: {{ menu_items(backup.menu, backup.packages) }}
    - require:
      - qvm: {{ backup.template }}

# Grow only: qvm-volume cannot shrink, and a bigger volume is left alone.
{{ backup.appvm }}-private-size:
  cmd.run:
    - name: qvm-volume extend {{ backup.appvm }}:private {{ backup.private_size }}
    - unless: test "$(qvm-volume info {{ backup.appvm }}:private size)" -ge {{ backup.private_size }}
    - require:
      - qvm: {{ backup.appvm }}

# App menu entries live in the dom0 user's home, so qvm-appmenus runs as each
# member of the qubes group. Apps the template does not have yet are skipped;
# Qubes adds them when the template state installs them.
{{ backup.appvm }}-appmenus:
  cmd.run:
    - name: |
        for u in $(getent group qubes | cut -d: -f4 | tr , ' '); do
          runuser -u "$u" -- qvm-appmenus --update --force {{ backup.appvm }}
        done
    - onchanges:
      - qvm: {{ backup.appvm }}
