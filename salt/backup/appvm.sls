{% from 'backup/settings.jinja' import backup %}
# backup.appvm — runs in the AppVM (backup).
#
# Installs the rclone mount script used by dom0/bin/qube_backup. /home is
# persistent in an AppVM, so it goes in ~/bin. The rclone remote (BB01: in
# ~/.config/rclone/rclone.conf) holds credentials and is set up by hand.
mount-backup:
  file.managed:
    - name: {{ backup.home }}/bin/mount-backup
    - source: salt://backup/files/mount-backup
    - user: {{ backup.user }}
    - group: {{ backup.user }}
    - mode: '0755'
    - makedirs: True
