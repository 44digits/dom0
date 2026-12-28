{% from 'gis/settings.jinja' import gis %}
# gis.desktop — runs in the AppVM (gis-desktop).
#
# Keeps Docker images and volumes across reboots (bind-dirs, from the next
# start of the qube), installs the vim dotfiles and shows the git branch in
# the bash prompt.
#
# PostgreSQL in gis-server is at localhost:{{ gis.pg_port }} here (gis-pg-forward), e.g.
#   psql -h localhost -d {{ gis.db_name }}
# with the password from gis-server:~/.config/gis/db-password (see gis.server).

include:
  - dotfiles.vim
  - git

/rw/config/qubes-bind-dirs.d/50_gis.conf:
  file.managed:
    - makedirs: True
    - mode: '0644'
    - contents: |
        # Managed by salt (gis.desktop)
        binds+=( '/var/lib/docker' )
