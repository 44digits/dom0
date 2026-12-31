{% from 'trusted/settings.jinja' import trusted %}
{% from 'macros/menu.jinja' import menu_items %}
# trusted.create — runs in dom0.
#
# Clones the trusted template, then creates the AppVMs in trusted.appvms on it
# (email, fin and gpg) and grows their private volumes. A qube that already
# exists is kept, with its data, and moved to this template and these prefs:
# shut it down first. Also sets each qube's app menu to its menu list.

{{ trusted.template }}:
  qvm.clone:
    - source: {{ trusted.base_template }}

{% for name, vm in trusted.appvms.items() %}
{{ name }}:
  qvm.vm:
    - present:
      - template: {{ trusted.template }}
      - label: {{ vm.label }}
    - prefs:
      - template: {{ trusted.template }}
      - label: {{ vm.label }}
      - netvm: '{{ vm.netvm }}'
      - memory: {{ vm.memory }}
      - maxmem: {{ vm.maxmem }}
      - vcpus: {{ vm.vcpus }}
      - qrexec_timeout: {{ trusted.qrexec_timeout }}
    - features:
      - set:
        - menu-items: {{ menu_items(vm.menu, trusted.packages) }}
    - require:
      - qvm: {{ trusted.template }}
{% if vm.private_size %}
# Grow only: qvm-volume cannot shrink, and a bigger volume is left alone.
{{ name }}-private-size:
  cmd.run:
    - name: qvm-volume extend {{ name }}:private {{ vm.private_size }}
    - unless: test "$(qvm-volume info {{ name }}:private size)" -ge {{ vm.private_size }}
    - require:
      - qvm: {{ name }}
{% endif %}
# App menu entries live in the dom0 user's home, so qvm-appmenus runs as each
# member of the qubes group. Apps the template does not have yet are skipped;
# Qubes adds them when the template state installs them.
{{ name }}-appmenus:
  cmd.run:
    - name: |
        for u in $(getent group qubes | cut -d: -f4 | tr , ' '); do
          runuser -u "$u" -- qvm-appmenus --update --force {{ name }}
        done
    - onchanges:
      - qvm: {{ name }}

{% endfor %}
