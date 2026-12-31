{# Debian's /usr/bin link to glib-compile-schemas is not in every template. #}
{% set compile_schemas = '/usr/bin/glib-compile-schemas' if grains['os_family'] == 'RedHat'
                         else '/usr/lib/x86_64-linux-gnu/glib-2.0/glib-compile-schemas' %}
# nemo — runs in a template that has nemo installed.
#
# Not a qube of its own: adds "Copy to VM" and "Move to VM" to nemo's
# right-click menu, makes list view nemo's default and opens nemo instead of
# thunar with Ctrl+Alt+F. /usr and /etc are inherited from the template, so
# every AppVM on it gets them. Works in Debian and Fedora templates. Include it
# from the template state that installs nemo (see gis.template).

{% for action in ['copy_to_vm', 'move_to_vm'] %}
/usr/share/nemo/actions/{{ action }}.nemo_action:
  file.managed:
    - source: salt://nemo/files/{{ action }}.nemo_action
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True
{% endfor %}

# List view by default; a view chosen in nemo's own preferences still wins.
# If nemo is not installed yet, its package recompiles the schemas later.
/usr/share/glib-2.0/schemas/30_nemo.gschema.override:
  file.managed:
    - source: salt://nemo/files/30_nemo.gschema.override
    - user: root
    - group: root
    - mode: '0644'

nemo-compile-schemas:
  cmd.run:
    - name: {{ compile_schemas }} /usr/share/glib-2.0/schemas
    - onchanges:
      - file: /usr/share/glib-2.0/schemas/30_nemo.gschema.override

# Xfce copies its default shortcuts into the home directory at the first
# login, so this only reaches qubes that have not been started yet. A home that
# already has ~/.config/xfce4 keeps its own shortcut: delete that folder from a
# backup before restoring it, or run once as the user:
#   xfconf-query -c xfce4-keyboard-shortcuts -p '/commands/custom/<Primary><Alt>f' -n -t string -s nemo
nemo-keyboard-shortcut:
  file.replace:
    - name: /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml
    - pattern: '(name="&lt;Primary&gt;&lt;Alt&gt;f" type="string" value=")[^"]*"'
    - repl: '\1nemo"'
    - backup: False
