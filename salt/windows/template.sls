{% from 'windows/settings.jinja' import windows %}
# windows.template — runs in the template (debian-13-xfce-windows).
#
# Installs Samba with its settings, Remmina for RDP, and nemo with its Copy/Move to VM
# actions. Samba starts only where the windows-share Qubes service is on, which
# windows.create turns on for windows-support.

include:
  - nemo

windows-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in windows.packages %}
      - {{ pkg }}
{%- endfor %}

/etc/samba/smb.conf:
  file.managed:
    - source: salt://windows/files/smb.conf
    - template: jinja
    - context:
        share: {{ windows.share }}
    - user: root
    - group: root
    - mode: '0644'
    - check_cmd: testparm -s
    - require:
      - pkg: windows-packages

/etc/systemd/system/smbd.service.d/qubes-service.conf:
  file.managed:
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True
    - contents: |
        # Managed by salt (windows.template): start only in qubes with
        # qvm-service <qube> windows-share on
        [Unit]
        ConditionPathExists=/var/run/qubes-service/windows-share

windows-systemd-reload:
  cmd.run:
    - name: systemctl daemon-reload
    - onchanges:
      - file: /etc/systemd/system/smbd.service.d/qubes-service.conf

windows-smbd:
  service.enabled:
    - name: smbd
    - require:
      - pkg: windows-packages

# Finds machines by their old NetBIOS names: not needed, Windows uses the address.
windows-nmbd:
  service.disabled:
    - name: nmbd
    - require:
      - pkg: windows-packages
