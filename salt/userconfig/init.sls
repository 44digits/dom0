{% set home = '/home/user' %}
{% set user = 'user' %}
# userconfig — runs in an AppVM: the user setup every AppVM gets.
#
# Not a qube of its own: include it from the AppVM state of each qube (see
# work.appvm). Installs the vim dotfiles, shows the git branch in the bash
# prompt and adds the bash aliases below. It also works in a qube without vim
# or git: the dotfiles are unused and the prompt stays as it was.
#
# Not here: nemo is set up in the template (see nemo), and the VM utilities
# are chosen per qube from salt/files/bin (see work.appvms).
#
# Only the marked block in ~/.bashrc is managed: edit it here, not in the
# qube. The rest of the file is left alone.

include:
  - dotfiles.vim
  - git

userconfig-bashrc:
  file.managed:
    - name: {{ home }}/.bashrc
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0644'
    - replace: False

userconfig-aliases:
  file.blockreplace:
    - name: {{ home }}/.bashrc
    - marker_start: '# >>> aliases (managed by salt: userconfig) >>>'
    - marker_end: '# <<< aliases (managed by salt: userconfig) <<<'
    - append_if_not_found: True
    - backup: False
    - content: |
        alias rm='rm -i'
    - require:
      - file: userconfig-bashrc
