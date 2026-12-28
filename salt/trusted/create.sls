{% from 'trusted/settings.jinja' import trusted %}
# trusted.create — runs in dom0.
#
# Clones the trusted template from the base template. An existing template
# with this name is kept as it is. No AppVM is created or changed.

{{ trusted.template }}:
  qvm.clone:
    - source: {{ trusted.base_template }}
