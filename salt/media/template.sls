{% from 'media/settings.jinja' import media %}
{% from 'macros/vm.jinja' import pinned_deb %}
# media.template — runs in the template (debian-13-xfce-media).
#
# Installs the video, music and book packages (media.packages), nemo's Copy/Move to
# VM actions, Firefox with its defaults and extensions, and FreeTube.

include:
  - firefox
  - nemo

media-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in media.packages %}
      - {{ pkg }}
{%- endfor %}

# FreeTube has no apt repository. Its releases are all marked beta, which is in the
# file name but not in the package version.
{{ pinned_deb('media-freetube', 'freetube', media.freetube_version,
              'https://github.com/FreeTubeApp/FreeTube/releases/download/v'
              ~ media.freetube_version ~ '-beta/freetube_' ~ media.freetube_version ~ '_beta_amd64.deb',
              media.freetube_sha256, media.updates_proxy, 'media-packages') }}
