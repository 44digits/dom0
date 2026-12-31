{% from 'comms/settings.jinja' import comms %}
{% from 'macros/vm.jinja' import pinned_deb %}
# comms.template — runs in the template (debian-13-xfce-comms).
#
# Installs nemo with its Copy/Move to VM actions, Firefox with its defaults and
# extensions, Slack and Zoom.

include:
  - firefox
  - nemo

comms-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in comms.packages %}
      - {{ pkg }}
{%- endfor %}

# Slack, from its apt repository; it updates with the template. The key is a copy of
# https://packagecloud.io/slacktechnologies/slack/gpgkey
# Key fingerprint: DB08 5A08 CA13 B8AC B917 E0F6 D938 EC0D 0386 51BD
# The Slack package writes a source entry of its own, to this same file, so ours is
# only put in place if missing: two entries for one repository, with different
# keys, would stop apt.
/etc/apt/keyrings/slack.asc:
  file.managed:
    - source: salt://comms/files/slack.asc
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True

/etc/apt/sources.list.d/slack.list:
  file.managed:
    - contents: deb [arch=amd64 signed-by=/etc/apt/keyrings/slack.asc] https://packagecloud.io/slacktechnologies/slack/debian/ jessie main
    - user: root
    - group: root
    - mode: '0644'
    - replace: False
    - require:
      - file: /etc/apt/keyrings/slack.asc

slack-desktop:
  pkg.installed:
    - refresh: True
    - require:
      - file: /etc/apt/sources.list.d/slack.list

# Zoom has no apt repository.
{{ pinned_deb('comms-zoom', 'zoom', comms.zoom_version,
              'https://cdn.zoom.us/prod/' ~ comms.zoom_version ~ '/zoom_amd64.deb',
              comms.zoom_sha256, comms.updates_proxy, 'comms-packages') }}
