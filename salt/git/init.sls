{% set home = '/home/user' %}
{% set user = 'user' %}
{% set prompt = '/usr/share/git-core/contrib/completion/git-prompt.sh' if grains['os_family'] == 'RedHat'
                else '/usr/lib/git-core/git-sh-prompt' %}
# git — runs in an AppVM whose template has git installed.
#
# Not a qube of its own: sets a coloured bash prompt that shows the git branch,
# with * for unstaged and + for staged changes. Include it from the state of each qube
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
            case "$TERM" in
            xterm-color|*-256color)
                PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]$(__git_ps1 " (%s) ")\$ '
                ;;
            *)
                PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w$(__git_ps1 " (%s) ")\$ '
                ;;
            esac
            # In a terminal window, set the title to user@host: dir
            case "$TERM" in
            xterm*|rxvt*)
                PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
                ;;
            esac
        fi
    - require:
      - file: git-bashrc
