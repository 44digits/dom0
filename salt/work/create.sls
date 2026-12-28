{% from 'work/settings.jinja' import work %}
# work.create — runs in dom0.
#
# Clones the work template, creates the work AppVM on it and grows its
# private volume. If a qube named work already exists it is kept, with its
# data, and moved to this template and these prefs: shut it down first.
# Also adds work.menu to the qube's app menu.

{#
  menu-items holds the qube's whole menu, so start from its current list (as
  set in the qube's Settings), or on a first build from the defaults it will
  get from the template or base template, and add work.menu. If no list is
  found, leave the menu alone.
#}
{% set current = [] %}
{% for vm, feature in [(work.appvm, 'menu-items'),
                       (work.template, 'default-menu-items'),
                       (work.base_template, 'default-menu-items')] if not current %}
{%   set result = salt['cmd.run_all']('qvm-features ' ~ vm ~ ' ' ~ feature,
                                      python_shell=False, ignore_retcode=True) %}
{%   if result.retcode == 0 %}{% do current.extend(result.stdout.split()) %}{% endif %}
{% endfor %}
{% set menu = [] %}
{% for item in current + work.menu if current %}
{%   if item not in menu %}{% do menu.append(item) %}{% endif %}
{% endfor %}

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
{%- if menu %}
    - features:
      - set:
        - menu-items: {{ menu | join(' ') }}
{%- endif %}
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
