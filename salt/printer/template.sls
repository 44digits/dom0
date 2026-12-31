{% from 'printer/settings.jinja' import printer %}
{% from 'macros/vm.jinja' import pinned_file %}
# printer.template — runs in the template (debian-13-xfce-printer).
#
# Installs CUPS, SANE, the PDF and image tools the utilities use, nemo's Copy/Move to
# VM actions, Brother's driver and the firmware of the ScanSnap S300. The print
# queue and the scanner are set up here, and both AppVMs inherit them.
#
# This accepts Brother's licence for you: see files/install-brother.exp.

include:
  - nemo

printer-packages:
  pkg.installed:
    - refresh: True
    - pkgs:
{%- for pkg in printer.packages %}
      - {{ pkg }}
{%- endfor %}

# Needs the cups service, which printer.create turns on; a template that was already
# running then has to be restarted.
printer-cups:
  service.running:
    - name: cups
    - require:
      - pkg: printer-packages

/usr/local/sbin/install-brother.exp:
  file.managed:
    - source: salt://printer/files/install-brother.exp
    - user: root
    - group: root
    - mode: '0755'

# The installer's exit code says nothing, so install-brother.exp checks the result
# itself. Its log and the drivers are in /var/cache/brother-driver.
printer-brother-driver:
  cmd.run:
    - shell: /bin/bash
    - name: |
        set -euo pipefail
        tmp=$(mktemp -d -p /var/tmp)
        trap 'rm -rf "$tmp"' EXIT
        curl -fsSL --proxy {{ printer.updates_proxy }} -o "$tmp/{{ printer.installer }}.gz" \
            '{{ printer.installer_url }}/{{ printer.installer }}.gz'
        gunzip "$tmp/{{ printer.installer }}.gz"
        echo "{{ printer.installer_sha256 }}  $tmp/{{ printer.installer }}" | sha256sum -c --quiet -
        export http_proxy={{ printer.updates_proxy }} https_proxy={{ printer.updates_proxy }}
        /usr/local/sbin/install-brother.exp "$tmp/{{ printer.installer }}" {{ printer.model }} {{ printer.address }}
    - unless: /usr/local/sbin/install-brother.exp --check {{ printer.model }} {{ printer.address }}
    - require:
      - file: /usr/local/sbin/install-brother.exp
      - service: printer-cups

# libsane1 already supports the ScanSnap S300 and looks for its firmware here.
{{ pinned_file('printer-scansnap-firmware', '/usr/share/sane/epjitsu/300_0C00.nal',
               printer.scansnap_url, printer.scansnap_sha256, printer.updates_proxy) }}
