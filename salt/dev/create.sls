{% from 'dev/settings.jinja' import dev %}
# dev.create — runs in dom0.
#
# Clones the dev template, creates the dev AppVM on it and grows its
# private volume. A template or qube that already has one of these names is
# kept and reused, so rename an older one first (see the README).
# Also adds dev.menu to the qube's app menu.

{#
  menu-items holds the qube's whole menu, so start from its current list (as
  set in the qube's Settings), or on a first build from the defaults it will
  get from the template or base template, and add dev.menu. If no list is
  found, leave the menu alone.
#}
{% set current = [] %}
{% for vm, feature in [(dev.appvm, 'menu-items'),
                       (dev.template, 'default-menu-items'),
                       (dev.base_template, 'default-menu-items')] if not current %}
{%   set result = salt['cmd.run_all']('qvm-features ' ~ vm ~ ' ' ~ feature,
                                      python_shell=False, ignore_retcode=True) %}
{%   if result.retcode == 0 %}{% do current.extend(result.stdout.split()) %}{% endif %}
{% endfor %}
{% set menu = [] %}
{% for item in current + dev.menu if current %}
{%   if item not in menu %}{% do menu.append(item) %}{% endif %}
{% endfor %}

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
{%- if menu %}
    - features:
      - set:
        - menu-items: {{ menu | join(' ') }}
{%- endif %}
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
