{% from 'printer/settings.jinja' import printer %}
{% from 'macros/dom0.jinja' import clone_template, create_appvm with context %}
# printer.create — runs in dom0.
#
# Clones the printer template, then creates the AppVMs in printer.appvms on it
# (printer and scanner), sets their app menus and grows their private volumes. An older
# qube or template with one of these names is not touched: back it up and rename it
# first.
# Other qubes reach the printer through the rule that bootstrap/dom0-setup adds.

{{ clone_template(printer.template, printer.base_template) }}
# The driver's installer adds a print queue, so CUPS has to run in the template too.
{{ printer.template }}-cups:
  qvm.service:
    - name: {{ printer.template }}
    - enable:
      - cups
    - require:
      - qvm: {{ printer.template }}

{% for name, vm in printer.appvms.items() %}
{{ create_appvm(name, vm, printer.template, printer.packages) }}
{% endfor %}
