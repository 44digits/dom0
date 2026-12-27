{% from 'backup/settings.jinja' import backup %}
# backup.appvm — runs in the AppVM (backup).
#
# Installs every script in backup/files/bin into ~/bin, including mount-backup,
# the rclone mount script used by dom0/bin/qube_backup. /home is persistent in
# an AppVM. Other files already in ~/bin are left alone. The scripts are only
# installed, never run. The rclone remotes (BB01: and S3: in
# ~/.config/rclone/rclone.conf) hold credentials and are set up by hand.
backup-bin:
  file.recurse:
    - name: {{ backup.home }}/bin
    - source: salt://backup/files/bin
    - user: {{ backup.user }}
    - group: {{ backup.user }}
    - file_mode: '0755'
    - dir_mode: '0755'
