{% from 'work/settings.jinja' import work %}
# work.appvm — runs in the AppVM (work).
#
# Includes the shared user setup (see userconfig), and installs the VM utilities
# listed in work.utils from salt/files/bin into /usr/local/bin, which
# is persistent in an AppVM. The packages they use are in the template.
# startUp, which starts Claude Desktop, WorkFlowy and Workflowy MCP, goes there
# too, and both it and the scripts in work.apps get an app menu entry.

include:
  - userconfig

{% for name in work.utils %}
/usr/local/bin/{{ name }}:
  file.managed:
    - source: salt://files/bin/{{ name }}
    - user: root
    - group: root
    - mode: '0755'
{% endfor %}

/usr/local/bin/startUp:
  file.managed:
    - source: salt://work/files/startUp
    - user: root
    - group: root
    - mode: '0755'

{% for name in work.apps %}
/usr/local/share/applications/{{ name }}.desktop:
  file.managed:
    - source: salt://files/applications/{{ name }}.desktop
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True
    - require:
      - file: /usr/local/bin/{{ name }}
{% endfor %}

/usr/local/share/applications/startUp.desktop:
  file.managed:
    - source: salt://work/files/startUp.desktop
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True
    - require:
      - file: /usr/local/bin/startUp

# Tell dom0 about these entries. Templates do this after installing packages; an
# AppVM has to ask. work.create puts them in the qube's app menu.
work-sync-appmenus:
  cmd.run:
    - name: /usr/lib/qubes/qrexec-client-vm dom0 qubes.SyncAppMenus /etc/qubes-rpc/qubes.GetAppmenus
    - onchanges:
      - file: /usr/local/share/applications/startUp.desktop
{%- for name in work.apps %}
      - file: /usr/local/share/applications/{{ name }}.desktop
{%- endfor %}
