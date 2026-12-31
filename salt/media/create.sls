{% from 'media/settings.jinja' import media %}
{% from 'macros/dom0.jinja' import clone_template, create_appvm with context %}
# media.create — runs in dom0.
#
# Clones the media template, then creates the AppVMs in media.appvms on it (media
# and epub), sets their app menus and grows their private volumes. An older
# qube or template with one of these names is not touched: back it up and rename it
# first.

{{ clone_template(media.template, media.base_template) }}
{% for name, vm in media.appvms.items() %}
{{ create_appvm(name, vm, media.template, media.packages) }}
{% endfor %}
