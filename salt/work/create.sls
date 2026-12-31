{% from 'work/settings.jinja' import work %}
{% from 'macros/menu.jinja' import menu_items %}
# work.create — runs in dom0.
#
# Clones the work template, creates the work AppVM on it and grows its
# private volume. If a qube named work already exists it is kept, with its
# data, and moved to this template and these prefs: shut it down first.
# Also sets the qube's app menu to work.menu.

{{ work.template }}:
  qvm.clone:
    - source: {{ work.base_template }}

{{ work.appvm }}:
  qvm.vm:
    - present:
      - template: {{ work.template }}
      - label: {{ work.label }}
    - prefs:
      - template: {{ work.template }}
      - label: {{ work.label }}
      - netvm: '{{ work.netvm }}'
      - memory: {{ work.memory }}
      - maxmem: {{ work.maxmem }}
      - vcpus: {{ work.vcpus }}
      - qrexec_timeout: {{ work.qrexec_timeout }}
    - features:
      - set:
        - menu-items: {{ menu_items(work.menu, work.packages) }}
    - require:
      - qvm: {{ work.template }}

# Grow only: qvm-volume cannot shrink, and a bigger volume is left alone.
{{ work.appvm }}-private-size:
  cmd.run:
    - name: qvm-volume extend {{ work.appvm }}:private {{ work.private_size }}
    - unless: test "$(qvm-volume info {{ work.appvm }}:private size)" -ge {{ work.private_size }}
    - require:
      - qvm: {{ work.appvm }}

# App menu entries live in the dom0 user's home, so qvm-appmenus runs as each
# member of the qubes group. Apps the template does not have yet are skipped;
# Qubes adds them when the template state installs them.
{{ work.appvm }}-appmenus:
  cmd.run:
    - name: |
        for u in $(getent group qubes | cut -d: -f4 | tr , ' '); do
          runuser -u "$u" -- qvm-appmenus --update --force {{ work.appvm }}
        done
    - onchanges:
      - qvm: {{ work.appvm }}
