{% from 'windows/settings.jinja' import windows %}
{% from 'macros/dom0.jinja' import clone_template, create_appvm with context %}
# windows.create — runs in dom0.
#
# Clones the template and creates windows-support on it, sets its app menu and grows
# its private volume. An older
# qube or template with one of these names is not touched: back it up and rename it
# first.
# Windows qubes are not made or changed here. To connect one, use windows-support as
# its net qube.

{{ clone_template(windows.template, windows.base_template) }}
{% for name, vm in windows.appvms.items() %}
{{ create_appvm(name, vm, windows.template, windows.packages) }}
{% endfor %}
