# dev.appvm — runs in the AppVM (dev).
#
# Keeps Docker images and volumes across reboots (bind-dirs, from the next
# start of the qube) and includes the shared user setup (see userconfig).

include:
  - userconfig

/rw/config/qubes-bind-dirs.d/50_dev.conf:
  file.managed:
    - makedirs: True
    - mode: '0644'
    - contents: |
        # Managed by salt (dev.appvm)
        binds+=( '/var/lib/docker' )
