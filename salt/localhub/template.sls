{% from 'localhub/settings.jinja' import localhub %}
# localhub.template — runs in the template (debian-13-xfce-ansible).
#
# Debian's full "ansible" package bundles the collections the localhub
# project uses (community.docker, community.general, ansible.posix), so
# ansible-galaxy is only needed for extra roles. Also adds nemo's
# Copy/Move to VM actions.

include:
  - nemo

localhub-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in localhub.packages %}
      - {{ pkg }}
{%- endfor %}
