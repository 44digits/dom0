{% from 'work/settings.jinja' import work %}
# work.create — runs in dom0.
#
# Clones the work template, creates the work AppVM on it and grows its
# private volume. If a qube named work already exists it is kept, with its
# data, and moved to this template and these prefs: shut it down first.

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
    - require:
      - qvm: {{ work.template }}

# Grow only: qvm-volume cannot shrink, and a bigger volume is left alone.
{{ work.appvm }}-private-size:
  cmd.run:
    - name: qvm-volume extend {{ work.appvm }}:private {{ work.private_size }}
    - unless: test "$(qvm-volume info {{ work.appvm }}:private size)" -ge {{ work.private_size }}
    - require:
      - qvm: {{ work.appvm }}
