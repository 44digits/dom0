{% from 'trusted/settings.jinja' import trusted %}
{% set vm = trusted.appvms[grains['id']] %}
# trusted.appvm — runs in each AppVM in trusted.appvms (email, fin and gpg).
#
# Includes the shared user setup, with the vim dotfiles (see userconfig), and
# installs the VM utilities listed for this qube in trusted.appvms from
# salt/utils/files/bin into /usr/local/bin, which is persistent in an AppVM.
# The packages they use are in the template.
#
# Split GPG (https://www.qubes-os.org/doc/split-gpg/): the gpg qube keeps the
# private keys, and other qubes use them through qubes-gpg-client-wrapper.
# Keys are not handled here: create or import them in the gpg qube by hand. The
# dom0 policy comes from bootstrap/dom0-setup.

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

{% if vm.gpg_autoaccept is defined %}
# The split GPG service runs in a login shell, which reads ~/.bash_profile if
# there is one and ~/.profile if not, so the block goes in the one in use.
{% for profile, check in [('.bash_profile', 'onlyif'), ('.profile', 'unless')] %}
trusted-gpg-autoaccept-{{ profile }}:
  file.blockreplace:
    - name: /home/user/{{ profile }}
    - marker_start: '# >>> split GPG (managed by salt: trusted) >>>'
    - marker_end: '# <<< split GPG (managed by salt: trusted) <<<'
    - append_if_not_found: True
    - backup: False
    - content: export QUBES_GPG_AUTOACCEPT={{ vm.gpg_autoaccept }}
    - {{ check }}: test -e /home/user/.bash_profile
{% endfor %}
{% endif %}
