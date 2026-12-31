{% from 'work/settings.jinja' import work %}
{% from 'macros/dom0.jinja' import clone_template, create_appvm with context %}
# work.create — runs in dom0.
#
# Clones the work template, then creates the AppVMs in work.appvms on it (work and
# study), sets their app menus and grows their private volumes. An older
# qube with one of these names is not touched: back it up and rename it first.

{{ clone_template(work.template, work.base_template, adopt=True) }}
{% for name, vm in work.appvms.items() %}
{{ create_appvm(name, vm, work.template, work.packages) }}
{% endfor %}
