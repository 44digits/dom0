{% from 'localhub/settings.jinja' import localhub %}
# localhub.template — runs in the template (debian-13-xfce-ansible).
#
# Debian's full "ansible" package bundles the collections the localhub
# project uses (community.docker, community.general, ansible.posix), so
# ansible-galaxy is only needed for extra roles.

localhub-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in localhub.packages %}
      - {{ pkg }}
{%- endfor %}
