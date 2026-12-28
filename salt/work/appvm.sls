{% from 'work/settings.jinja' import work %}
# work.appvm — runs in the AppVM (work).
#
# Shows the git branch in the bash prompt, and installs the VM utilities
# listed in work.utils from salt/utils/files/bin into /usr/local/bin, which
# is persistent in an AppVM. The packages they use are in the template.

include:
  - git

{% for name in work.utils %}
/usr/local/bin/{{ name }}:
  file.managed:
    - source: salt://utils/files/bin/{{ name }}
    - user: root
    - group: root
    - mode: '0755'
{% endfor %}
