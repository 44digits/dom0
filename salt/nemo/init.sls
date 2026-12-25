# nemo — runs in a template that has nemo installed.
#
# Not a qube of its own: adds "Copy to VM" and "Move to VM" to nemo's
# right-click menu. /usr is inherited from the template, so every AppVM on it
# gets the actions. Include it from the template state that installs nemo
# (see gis.template).

{% for action in ['copy_to_vm', 'move_to_vm'] %}
/usr/share/nemo/actions/{{ action }}.nemo_action:
  file.managed:
    - source: salt://nemo/files/{{ action }}.nemo_action
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True
{% endfor %}
