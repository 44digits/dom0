{% from 'trusted/settings.jinja' import trusted %}
# trusted.template — runs in the template (debian-13-xfce-trusted).
#
# Installs the packages that qube_admin lists for its [min] template (without
# nautilus), the ones the AppVMs' utilities need, and nemo's Copy/Move to VM
# actions. Everything comes from the Debian and Qubes repositories the base
# template already uses; keep it that way.

include:
  - nemo

trusted-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in trusted.packages %}
      - {{ pkg }}
{%- endfor %}
