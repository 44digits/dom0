{% from 'firefox/settings.jinja' import firefox %}
{% if grains['os_family'] == 'RedHat' %}
{%   set package = 'firefox' %}
{%   set syspref = '/usr/lib64/firefox/browser/defaults/preferences/syspref.js' %}
{%   set bookmarks = '/etc/firefox/bookmarks.html' %}
{% else %}
{%   set package = 'firefox-esr' %}
{%   set syspref = '/etc/firefox-esr/syspref.js' %}
{%   set bookmarks = '/etc/firefox-esr/bookmarks.html' %}
{% endif %}
# firefox — runs in a template: Firefox defaults and extensions.
#
# Not a qube of its own: /usr and /etc are inherited from the template, so
# every AppVM and disposable on it gets them. Works in Debian and Fedora
# templates. Include it from the template state (see disp.template and
# work.template).
#
# Everything is a default that can be changed in Firefox, with two
# exceptions: the extensions can be turned off but not removed, and a primary
# password can be changed but not removed. Settings already changed in an
# existing profile win over these defaults.
#
# syspref.js holds the plain preferences, and replaces any earlier copy.
# policies.json holds what a preference cannot do. For banking, see
# firefox.clean.

{{ package }}:
  pkg.installed

{{ syspref }}:
  file.managed:
    - source: salt://firefox/files/syspref.js
    - user: root
    - group: root
    - mode: '0644'
    - require:
      - pkg: {{ package }}

/etc/firefox/policies/policies.json:
  file.managed:
    - source: salt://firefox/files/policies.json.jinja
    - template: jinja
    - context:
        extensions: {{ firefox.extensions | json }}
        search_engine: {{ firefox.search_engine | json }}
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True

# Remove the start page that older templates have; the home page is blank now.
{{ bookmarks }}:
  file.absent
{%- if grains['os_family'] == 'Debian' %}

# Open links in Firefox, also when Chromium is installed. A default browser
# chosen in a qube still wins.
/etc/xdg/mimeapps.list:
  file.managed:
    - source: salt://firefox/files/mimeapps.list
    - user: root
    - group: root
    - mode: '0644'
{%- endif %}
