{% from 'dev/settings.jinja' import dev %}
{% from 'macros/menu.jinja' import menu_items %}
# dev.create — runs in dom0.
#
# Clones the dev template, creates the dev AppVM on it and grows its
# private volume. A template or qube that already has one of these names is
# kept and reused, so rename an older one first (see the README).
# Also sets the qube's app menu to dev.menu.

{{ dev.template }}:
  qvm.clone:
    - source: {{ dev.base_template }}

{{ dev.appvm }}:
  qvm.vm:
    - present:
      - template: {{ dev.template }}
      - label: {{ dev.label }}
    - prefs:
      - template: {{ dev.template }}
      - label: {{ dev.label }}
      - netvm: '{{ dev.netvm }}'
      - memory: {{ dev.memory }}
      - maxmem: {{ dev.maxmem }}
      - vcpus: {{ dev.vcpus }}
      - qrexec_timeout: {{ dev.qrexec_timeout }}
    - features:
      - set:
        - menu-items: {{ menu_items(dev.menu, dev.packages) }}
    - require:
      - qvm: {{ dev.template }}

# Grow only: qvm-volume cannot shrink, and a bigger volume is left alone.
{{ dev.appvm }}-private-size:
  cmd.run:
    - name: qvm-volume extend {{ dev.appvm }}:private {{ dev.private_size }}
    - unless: test "$(qvm-volume info {{ dev.appvm }}:private size)" -ge {{ dev.private_size }}
    - require:
      - qvm: {{ dev.appvm }}

# App menu entries live in the dom0 user's home, so qvm-appmenus runs as each
# member of the qubes group. Apps the template does not have yet are skipped;
# Qubes adds them when the template state installs them.
{{ dev.appvm }}-appmenus:
  cmd.run:
    - name: |
        for u in $(getent group qubes | cut -d: -f4 | tr , ' '); do
          runuser -u "$u" -- qvm-appmenus --update --force {{ dev.appvm }}
        done
    - onchanges:
      - qvm: {{ dev.appvm }}
