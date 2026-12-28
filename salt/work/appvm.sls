{% from 'work/settings.jinja' import work %}
# work.appvm — runs in the AppVM (work).
#
# Includes the shared user setup (see userconfig), and installs the VM utilities
# listed in work.utils from salt/utils/files/bin into /usr/local/bin, which
# is persistent in an AppVM. The packages they use are in the template.
# startUp, which starts Claude Desktop, WorkFlowy and Workflowy MCP, goes there
# too.

include:
  - userconfig

{% for name in work.utils %}
/usr/local/bin/{{ name }}:
  file.managed:
    - source: salt://utils/files/bin/{{ name }}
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
