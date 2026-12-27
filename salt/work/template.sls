{% from 'work/settings.jinja' import work %}
# work.template — runs in the template (debian-13-xfce-work).
#
# Installs the desktop, office, graphics and LaTeX packages that qube_admin
# lists for its [plus] template, and nemo's Copy/Move to VM actions.

include:
  - nemo

work-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in work.packages %}
      - {{ pkg }}
{%- endfor %}
