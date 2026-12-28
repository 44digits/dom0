{% from 'backup/settings.jinja' import backup %}
# backup.template — runs in the template (fedora-43-xfce-backup).
#
# rclone + fuse3 for mount-backup, openssh-server and rsync for qube_backup,
# which reaches the backup qube with qvm-connect-tcp 2222:backup:22,
# nemo (with the Copy/Move to VM actions, list view and Ctrl+Alt+F), and git.

include:
  - nemo

backup-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in backup.packages %}
      - {{ pkg }}
{%- endfor %}

backup-sshd:
  service.enabled:
    - name: sshd
    - require:
      - pkg: backup-packages
