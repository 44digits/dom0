{% from 'disp/settings.jinja' import disp %}
# disp.create — runs in dom0.
#
# Clones the disposable's template and creates fedora-disp on it. Existing
# ones are kept; an existing fedora-disp is moved to this template and these
# prefs: shut it down first. Also adds disp.menu to its app menu, which is the
# menu for new disposables too.

{#
  menu-items holds the qube's whole menu, so start from its current list (as
  set in the qube's Settings), or on a first build from the defaults it will
  get from the template or base template, and add disp.menu. If no list is
  found, leave the menu alone.
#}
{% set current = [] %}
{% for vm, feature in [(disp.appvm, 'menu-items'),
                       (disp.template, 'default-menu-items'),
                       (disp.base_template, 'default-menu-items')] if not current %}
{%   set result = salt['cmd.run_all']('qvm-features ' ~ vm ~ ' ' ~ feature,
                                      python_shell=False, ignore_retcode=True) %}
{%   if result.retcode == 0 %}{% do current.extend(result.stdout.split()) %}{% endif %}
{% endfor %}
{% set menu = [] %}
{% for item in current + disp.menu if current %}
{%   if item not in menu %}{% do menu.append(item) %}{% endif %}
{% endfor %}

{{ disp.template }}:
  qvm.clone:
    - source: {{ disp.base_template }}

{{ disp.appvm }}:
  qvm.vm:
    - present:
      - template: {{ disp.template }}
      - label: {{ disp.label }}
    - prefs:
      - template: {{ disp.template }}
      - label: {{ disp.label }}
      - netvm: {{ disp.netvm }}
      - memory: {{ disp.memory }}
      - maxmem: {{ disp.maxmem }}
      - vcpus: {{ disp.vcpus }}
      - qrexec_timeout: {{ disp.qrexec_timeout }}
      - template_for_dispvms: True
    - features:
      - set:
        - appmenus-dispvm: '1'
{%- if menu %}
        - menu-items: {{ menu | join(' ') }}
{%- endif %}
    - require:
      - qvm: {{ disp.template }}

# App menu entries live in the dom0 user's home, so qvm-appmenus runs as each
# member of the qubes group. Apps dom0 does not know yet are skipped;
# they are added when disp.appvm reports them.
{{ disp.appvm }}-appmenus:
  cmd.run:
    - name: |
        for u in $(getent group qubes | cut -d: -f4 | tr , ' '); do
          runuser -u "$u" -- qvm-appmenus --update --force {{ disp.appvm }}
        done
    - onchanges:
      - qvm: {{ disp.appvm }}
