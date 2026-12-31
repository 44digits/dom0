{% from 'vpn/settings.jinja' import vpn %}
{% from 'macros/dom0.jinja' import clone_template, create_appvm with context %}
# vpn.create — runs in dom0.
#
# Clones the VPN template, then creates sys-vpn and the disposable template vpn-disp
# on it, sets their app menus and grows vpn-disp's private volume. An older
# qube or template with one of these names is not touched: back it up and rename it
# first.
# The WireGuard configs are secrets, so they are not handled here: see vpn.appvm.

{{ clone_template(vpn.template, vpn.base_template) }}
{% for name, vm in vpn.appvms.items() %}
{{ create_appvm(name, vm, vpn.template, vpn.packages) }}
{% endfor %}
