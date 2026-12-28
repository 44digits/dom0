{% from 'backup/settings.jinja' import backup %}
# backup.appvm — runs in the AppVM (backup).
#
# Installs every script in backup/files/bin into ~/bin, including mount-backup,
# the rclone mount script used by dom0/bin/qube_backup. /home is persistent in
# an AppVM. Other files already in ~/bin are left alone. The scripts are only
# installed, never run. The rclone remotes (BB01: and S3: in
# ~/.config/rclone/rclone.conf) hold credentials and are set up by hand.
# Also includes the shared user setup (see userconfig).

include:
  - userconfig

backup-bin:
  file.recurse:
    - name: {{ backup.home }}/bin
    - source: salt://backup/files/bin
    - user: {{ backup.user }}
    - group: {{ backup.user }}
    - file_mode: '0755'
    - dir_mode: '0755'

# Mount points used by mount-backup, mounts3 and md127_mount. One that is
# mounted is skipped: root cannot look inside a user's rclone mount, and the
# owner and mode would be set on the mounted disk instead of the folder.
{{ backup.home }}/mount:
  file.directory:
    - user: {{ backup.user }}
    - group: {{ backup.user }}
    - mode: '0755'
{% for dir in backup.mount_dirs %}
{{ backup.home }}/mount/{{ dir }}:
  file.directory:
    - user: {{ backup.user }}
    - group: {{ backup.user }}
    - mode: '0755'
    - unless: grep -qF ' {{ backup.home }}/mount/{{ dir }} ' /proc/mounts
    - require:
      - file: {{ backup.home }}/mount
{% endfor %}
