{% from 'media/settings.jinja' import media %}
{% from 'macros/vm.jinja' import install_utils %}
{% set vm = media.appvms[grains['id']] %}
# media.appvm — runs in each AppVM in media.appvms (media and epub).
#
# Includes the shared user setup (see userconfig) and installs the VM utilities
# listed for this qube. In media it also names machines on the home network:
# /etc/hosts resets at every start, so rc.local adds them again.

include:
  - userconfig

{{ install_utils(vm.utils) }}
{% if vm.hosts is defined %}
media-rc-local:
  file.managed:
    - name: /rw/config/rc.local
    - user: root
    - group: root
    - mode: '0755'
    - replace: False
    - contents: '#!/bin/sh'

media-rc-local-hosts:
  file.blockreplace:
    - name: /rw/config/rc.local
    - marker_start: '# >>> hosts (managed by salt: media) >>>'
    - marker_end: '# <<< hosts (managed by salt: media) <<<'
    - append_if_not_found: True
    - backup: False
    - content: |
        cat >>/etc/hosts <<'EOF'
{%- for host, address in vm.hosts.items() %}
        {{ address }} {{ host }}
{%- endfor %}
        EOF
    - require:
      - file: media-rc-local

# And now, without waiting for a restart
{% for host, address in vm.hosts.items() %}
media-host-{{ host }}:
  host.present:
    - name: {{ host }}
    - ip: {{ address }}
{% endfor %}
{% endif %}
