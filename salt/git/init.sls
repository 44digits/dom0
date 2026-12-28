{% set home = '/home/user' %}
{% set user = 'user' %}
{% set prompt = '/usr/share/git-core/contrib/completion/git-prompt.sh' if grains['os_family'] == 'RedHat'
                else '/usr/lib/git-core/git-sh-prompt' %}
# git — runs in an AppVM whose template has git installed.
#
# Not a qube of its own: shows the git branch in the bash prompt, with * for
# unstaged and + for staged changes. Include it from the state of each qube
# that wants it (see gis.desktop). Works in Debian and Fedora qubes, with the
# prompt script that comes with their git package.
#
# Only the marked block in ~/.bashrc is managed: edit it here, not in the
# qube. The rest of the file is left alone.

git-bashrc:
  file.managed:
    - name: {{ home }}/.bashrc
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0644'
    - replace: False

git-prompt:
  file.blockreplace:
    - name: {{ home }}/.bashrc
    - marker_start: '# >>> git prompt (managed by salt: git) >>>'
    - marker_end: '# <<< git prompt (managed by salt: git) <<<'
    - append_if_not_found: True
    - backup: False
    - content: |
        if [ -r {{ prompt }} ]; then
            source {{ prompt }}
            GIT_PS1_SHOWDIRTYSTATE=1
            PS1='\u@\h:\w$(__git_ps1 " (%s)")\$ '
        fi
    - require:
      - file: git-bashrc
