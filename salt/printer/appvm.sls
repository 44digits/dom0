{% from 'printer/settings.jinja' import printer %}
{% from 'macros/vm.jinja' import install_utils %}
{% set vm = printer.appvms[grains['id']] %}
# printer.appvm — runs in each AppVM in printer.appvms (printer and scanner).
#
# Includes the shared user setup (see userconfig) and installs the VM utilities
# listed for this qube. The drivers and their settings are in the template.
# scanner also gets ~/scans: scanBro saves in the folder it is started in.

include:
  - userconfig

{{ install_utils(vm.utils) }}
{% if grains['id'] == 'scanner' %}
/home/user/scans:
  file.directory:
    - user: user
    - group: user
    - mode: '0700'
{% endif %}
