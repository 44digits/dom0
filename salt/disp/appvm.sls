{% from 'disp/settings.jinja' import disp %}
# disp.appvm — runs in the disposable template (fedora-disp).
#
# Installs browserLaunch, with its app menu entry. It asks for a search or an
# address and opens it in Firefox, with or without extensions; firefox.clean
# installs the policies it needs for that. Also installs next-role, which opens
# the next-role web app over qrexec, and the VM utilities listed in disp.utils
# from salt/files/bin, and the menu entries in disp.apps. /usr/local is
# persistent here and every disposable inherits it.
# Everything in this qube's home folder is copied into every disposable: do
# not browse in it.

include:
  - firefox.clean

/usr/local/bin/browserLaunch:
  file.managed:
    - source: salt://disp/files/browserLaunch
    - user: root
    - group: root
    - mode: '0755'

/usr/local/share/applications/browserLaunch.desktop:
  file.managed:
    - source: salt://disp/files/browserLaunch.desktop
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True
    - require:
      - file: /usr/local/bin/browserLaunch

/usr/local/bin/next-role:
  file.managed:
    - source: salt://disp/files/next-role
    - user: root
    - group: root
    - mode: '0755'

{% for name in disp.utils %}
/usr/local/bin/{{ name }}:
  file.managed:
    - source: salt://files/bin/{{ name }}
    - user: root
    - group: root
    - mode: '0755'
{% endfor %}

{% for name in disp.apps %}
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

# Tell dom0 about the menu entries. Templates do this after installing packages;
# an AppVM has to ask. disp.create puts them in the qube's app menu.
disp-sync-appmenus:
  cmd.run:
    - name: /usr/lib/qubes/qrexec-client-vm dom0 qubes.SyncAppMenus /etc/qubes-rpc/qubes.GetAppmenus
    - onchanges:
      - file: /usr/local/share/applications/browserLaunch.desktop
{%- for name in disp.apps %}
      - file: /usr/local/share/applications/{{ name }}.desktop
{%- endfor %}
