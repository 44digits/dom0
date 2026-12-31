{% from 'vpn/settings.jinja' import vpn %}
{% from 'macros/vm.jinja' import install_utils %}
{% set vm = vpn.appvms[grains['id']] %}
# vpn.appvm — runs in sys-vpn and in the disposable template vpn-disp.
#
# sys-vpn: a kill switch, and one NetworkManager connection for each WireGuard config
# in /rw/config/vpn, named after its file. They do not connect by themselves: pick one
# from the network icon. The configs hold keys, so Salt does not install them. Put them
# there as root, mode 600, such as /rw/config/vpn/bulgaria.conf, and apply this again.
#
# vpn-disp: vpnStart, which opens Firefox, nemo and deluge: run it in a terminal.
# Everything in its home folder is copied into every disposable: do not browse in it.
{% if grains['id'] == vpn.server %}

include:
  - userconfig
{% endif %}

{{ install_utils(vm.utils) }}
{% if grains['id'] == vpn.server %}
# Runs each time the Qubes firewall starts.
/rw/config/qubes-firewall-user-script:
  file.managed:
    - source: salt://vpn/files/qubes-firewall-user-script
    - user: root
    - group: root
    - mode: '0755'

vpn-kill-switch:
  cmd.run:
    - name: /rw/config/qubes-firewall-user-script
    - onchanges:
      - file: /rw/config/qubes-firewall-user-script

/rw/config/vpn:
  file.directory:
    - user: root
    - group: root
    - mode: '0700'

{% if salt['file.find']('/rw/config/vpn', name='*.conf', type='f') %}
vpn-connections:
  cmd.run:
    - name: /usr/local/bin/vpnImport
    - unless: /usr/local/bin/vpnImport --check
    - require:
      - file: /usr/local/bin/vpnImport
      - cmd: vpn-kill-switch
{% else %}
vpn-no-configs:
  test.fail_without_changes:
    - name: >-
        There is no WireGuard config in /rw/config/vpn, so {{ vpn.server }} has no
        connection yet. Add one, such as bulgaria.conf, and apply this again.
{% endif %}
{% endif %}
