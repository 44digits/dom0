{% from 'windows/settings.jinja' import windows %}
{% from 'macros/vm.jinja' import install_utils, install_apps %}
{% set vm = windows.appvms[grains['id']] %}
# windows.appvm — runs in the AppVM (windows-support).
#
# Sets up the share, {{ windows.share }}, opens its port to the qubes behind this one,
# and installs clipToWindows and clipFromWindows with app menu entries.
#
# Samba keeps its passwords on the root volume, which resets at every start, so
# bind-dirs moves them to /rw. That takes effect at the next start, so:
#   1. apply this state
#   2. qvm-shutdown --wait windows-support && qvm-start windows-support
#   3. set the share's password in windows-support: sudo smbpasswd -a user
#
# Windows qubes can read the setup folder but not change it, because the script in it
# runs as administrator: it belongs to root, and so does the top of the share, where
# the sticky bit (1775) keeps others from renaming or deleting it.

include:
  - userconfig

{{ install_utils(vm.utils) }}
{{ install_apps(grains['id'], vm.apps) }}

/rw/config/qubes-bind-dirs.d/50_windows.conf:
  file.managed:
    - makedirs: True
    - mode: '0644'
    - contents: |
        # Managed by salt (windows.appvm)
        binds+=( '/var/lib/samba' )

{% if not salt['file.directory_exists']('/rw/bind-dirs/var/lib/samba') %}
windows-restart-needed:
  test.show_notification:
    - text: >-
        Restart {{ grains['id'] }}, then set the share's password in it with:
        sudo smbpasswd -a user. A password set before the restart is lost.
{% endif %}

{{ windows.share }}:
  file.directory:
    - user: root
    - group: user
    - mode: '1775'

{{ windows.share }}/setup:
  file.recurse:
    - source: salt://windows/files/setup
    - user: root
    - group: root
    - dir_mode: '0755'
    - file_mode: '0644'
    - require:
      - file: {{ windows.share }}

{{ windows.share }}/copypaste.txt:
  file.managed:
    - user: user
    - group: user
    - mode: '0664'
    - replace: False
    - require:
      - file: {{ windows.share }}

# Runs each time the Qubes firewall starts.
/rw/config/qubes-firewall-user-script:
  file.managed:
    - source: salt://windows/files/qubes-firewall-user-script
    - user: root
    - group: root
    - mode: '0755'

windows-firewall:
  cmd.run:
    - name: /rw/config/qubes-firewall-user-script
    - onchanges:
      - file: /rw/config/qubes-firewall-user-script
