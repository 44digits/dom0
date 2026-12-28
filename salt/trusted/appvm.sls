{% from 'trusted/settings.jinja' import trusted %}
{% set vm = trusted.appvms[grains['id']] %}
# trusted.appvm — runs in each AppVM in trusted.appvms (email, fin and gpg).
#
# Includes the shared user setup, with the vim dotfiles (see userconfig), and
# installs the VM utilities listed for this qube in trusted.appvms from
# salt/utils/files/bin into /usr/local/bin, which is persistent in an AppVM.
# The packages they use are in the template.

include:
  - userconfig

{% for name in vm.utils %}
/usr/local/bin/{{ name }}:
  file.managed:
    - source: salt://utils/files/bin/{{ name }}
    - user: root
    - group: root
    - mode: '0755'
{% endfor %}
