{% from 'trusted/settings.jinja' import trusted %}
# trusted.create — runs in dom0.
#
# Clones the trusted template, then creates the AppVMs in trusted.appvms on it
# (email, fin and gpg) and grows their private volumes. A qube that already
# exists is kept, with its data, and moved to this template and these prefs:
# shut it down first. Also adds each qube's menu to its app menu.

{{ trusted.template }}:
  qvm.clone:
    - source: {{ trusted.base_template }}

{#
  menu-items holds the qube's whole menu, so start from its current list (as
  set in the qube's Settings), or on a first build from the defaults it will
  get from the template or base template, and add the qube's menu. If no list
  is found, leave the menu alone.
#}
{% for name, vm in trusted.appvms.items() %}
{% set current = [] %}
{% for source, feature in [(name, 'menu-items'),
                           (trusted.template, 'default-menu-items'),
                           (trusted.base_template, 'default-menu-items')] if not current %}
{%   set result = salt['cmd.run_all']('qvm-features ' ~ source ~ ' ' ~ feature,
                                      python_shell=False, ignore_retcode=True) %}
{%   if result.retcode == 0 %}{% do current.extend(result.stdout.split()) %}{% endif %}
{% endfor %}
{% set menu = [] %}
{% for item in current + vm.menu if current %}
{%   if item not in menu %}{% do menu.append(item) %}{% endif %}
{% endfor %}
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
{%- if menu %}
    - features:
      - set:
        - menu-items: {{ menu | join(' ') }}
{%- endif %}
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
