{% from 'trusted/settings.jinja' import trusted %}
{% from 'macros/dom0.jinja' import clone_template, create_appvm with context %}
# trusted.create — runs in dom0.
#
# Clones the trusted template, then creates the AppVMs in trusted.appvms on it
# (email, files, fin and gpg), sets their app menus and grows their private
# volumes. An older qube or template with one of these names is not touched: back it
# up and rename it first.

{{ clone_template(trusted.template, trusted.base_template) }}
{% for name, vm in trusted.appvms.items() %}
{{ create_appvm(name, vm, trusted.template, trusted.packages) }}
{% endfor %}
