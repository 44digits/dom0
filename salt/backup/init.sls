# back2: rclone mount used by dom0/bin/qube_backup.
# /home is persistent in an AppVM, so this is applied to back2 itself.
mount-backup:
  file.managed:
    - name: /home/user/bin/mount-backup
    - source: salt://backup/files/mount-backup
    - user: user
    - group: user
    - mode: '0755'
    - makedirs: True
