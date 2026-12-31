{% from 'comms/settings.jinja' import comms %}
{% from 'macros/dom0.jinja' import clone_template, create_appvm with context %}
# comms.create — runs in dom0.
#
# Clones the comms template, then creates the AppVMs in comms.appvms on it (slack
# and zoom), sets their app menus and grows their private volumes. An older
# qube or template with one of these names is not touched: back it up and rename it
# first.

{{ clone_template(comms.template, comms.base_template) }}
{% for name, vm in comms.appvms.items() %}
{{ create_appvm(name, vm, comms.template, comms.packages) }}
{% endfor %}
