{% from 'gis/settings.jinja' import gis %}
{% set home = gis.home %}
{% set pw_file = home ~ '/.config/gis/db-password' %}
# gis.server — runs in the AppVM (gis-server).
#
# PostgreSQL starts here because dom0 turns on the gis-postgres service flag.
# Its data and config, and Docker's, live on the root volume, which resets at
# every reboot, so bind-dirs move them to /rw. bind-dirs take effect at the
# next start of the qube, and the first start copies the template's empty
# cluster over. The database is created only after that, so:
#   1. apply this state (writes the bind-dirs config)
#   2. qvm-shutdown --wait gis-server && qvm-start gis-server
#   3. apply again: creates the "{{ gis.db_user }}" role with a random password
#      (in {{ pw_file }}, created only if missing) and the
#      "{{ gis.db_name }}" database with the postgis extension
#
# To use the database from gis-desktop, copy the password over, for example
# into gis-desktop:~/.pgpass as
#   localhost:{{ gis.pg_port }}:{{ gis.db_name }}:{{ gis.db_user }}:<password>
# (chmod 600).
#
# Also includes the shared user setup (see userconfig).

include:
  - userconfig

/rw/config/qubes-bind-dirs.d/50_gis.conf:
  file.managed:
    - makedirs: True
    - mode: '0644'
    - contents: |
        # Managed by salt (gis.server)
        binds+=( '/var/lib/postgresql' )
        binds+=( '/etc/postgresql' )
        binds+=( '/var/lib/docker' )

{% if not salt['file.directory_exists']('/rw/bind-dirs/var/lib/postgresql') %}
gis-db-restart-needed:
  test.show_notification:
    - text: >-
        PostgreSQL bind-dirs are not active yet. Restart {{ gis.server }}
        (qvm-shutdown --wait {{ gis.server }} && qvm-start {{ gis.server }})
        and apply this state again to create the {{ gis.db_name }} database.
{% else %}
{{ home }}/.config/gis:
  file.directory:
    - user: {{ gis.user }}
    - group: {{ gis.user }}
    - mode: '0700'
    - makedirs: True

gis-db-password:
  cmd.run:
    - name: umask 077 && head -c 24 /dev/urandom | base64 | tr -d '/+=' > {{ pw_file }}
    - runas: {{ gis.user }}
    - creates: {{ pw_file }}
    - require:
      - file: {{ home }}/.config/gis

gis-postgresql:
  service.running:
    - name: postgresql@{{ gis.pg_version }}-main

# Role "{{ gis.db_user }}" matches the qube's login, so peer auth works here
# (plain psql); the password is for TCP connections, as from gis-desktop.
gis-db-role:
  cmd.run:
    - shell: /bin/bash
    - name: |
        set -euo pipefail
        runuser -u postgres -- psql -v ON_ERROR_STOP=1 -v pw="$(cat {{ pw_file }})" <<'SQL'
        CREATE ROLE "{{ gis.db_user }}" LOGIN CREATEDB PASSWORD :'pw';
        SQL
    - cwd: /tmp
    - unless: runuser -u postgres -- psql -tAc "SELECT 1 FROM pg_roles WHERE rolname='{{ gis.db_user }}'" | grep -q 1
    - require:
      - cmd: gis-db-password
      - service: gis-postgresql

gis-db:
  cmd.run:
    - name: createdb -O '{{ gis.db_user }}' '{{ gis.db_name }}'
    - runas: postgres
    - cwd: /tmp
    - unless: psql -tAc "SELECT 1 FROM pg_database WHERE datname='{{ gis.db_name }}'" | grep -q 1
    - require:
      - cmd: gis-db-role

gis-db-postgis:
  cmd.run:
    - name: psql -v ON_ERROR_STOP=1 -d '{{ gis.db_name }}' -c 'CREATE EXTENSION IF NOT EXISTS postgis'
    - runas: postgres
    - cwd: /tmp
    - unless: psql -d '{{ gis.db_name }}' -tAc "SELECT 1 FROM pg_extension WHERE extname='postgis'" | grep -q 1
    - require:
      - cmd: gis-db
{% endif %}
