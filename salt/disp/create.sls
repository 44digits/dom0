{% from 'disp/settings.jinja' import disp %}
# disp.create — runs in dom0.
#
# Clones the disposable's template and creates fedora-disp on it. Existing
# ones are kept; an existing fedora-disp is moved to this template and these
# prefs: shut it down first. Also sets its app menu to disp.menu, which is
# the menu for new disposables too.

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
        - menu-items: {{ disp.menu | join(' ') }}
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
