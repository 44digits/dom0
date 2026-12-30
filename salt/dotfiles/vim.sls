{% set home = '/home/user' %}
{% set user = 'user' %}
{# Folder names of the plugins in _vimrc: keep the two in step. #}
{% set plugins = ['vim-fugitive', 'vim-latex-live-preview', 'surround'] %}
# dotfiles.vim — runs in an AppVM; only useful with vim or gvim installed.
#
# Not a qube of its own: shared vim/gvim config, included from the
# shared user setup (see userconfig). Installs ~/.vimrc and ~/.gvimrc
# from salt/dotfiles/files. /home is persistent in an AppVM; the files are
# kept in step with this repo, so edit them here, not in the qube.
#
# Also installs vim-plug (https://github.com/junegunn/vim-plug), from the copy
# of release 0.15.0 in salt/dotfiles/files, and the plugins listed in _vimrc.
# The plugins come from GitHub, so they are skipped in a qube without network,
# git or vim. If GitHub cannot be reached, as behind a strict qube firewall,
# the state still succeeds: run :PlugInstall in vim later.

{% for name in ['vimrc', 'gvimrc'] %}
{{ home }}/.{{ name }}:
  file.managed:
    - source: salt://dotfiles/files/_{{ name }}
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0644'
{% endfor %}

{{ home }}/.vim/autoload/plug.vim:
  file.managed:
    - source: salt://dotfiles/files/plug.vim
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0644'
    - makedirs: True

# /qubes-gateway is only set in a qube that has a netvm.
vim-plugins:
  cmd.run:
    - name: |
        timeout 180 vim -N -u {{ home }}/.vimrc -i NONE -es -c 'PlugInstall --sync' -c 'qa!' </dev/null >/dev/null 2>&1
        for p in {{ plugins | join(' ') }}; do
          test -d {{ home }}/.vim/pluggs/$p || echo "$p is not installed: run :PlugInstall in vim"
        done
    - runas: {{ user }}
    - cwd: {{ home }}
    - env:
      - GIT_TERMINAL_PROMPT: '0'
    - onlyif:
      - command -v vim
      - command -v git
      - qubesdb-read /qubes-gateway
    - unless:
{%- for plugin in plugins %}
      - test -d {{ home }}/.vim/pluggs/{{ plugin }}
{%- endfor %}
    - require:
      - file: {{ home }}/.vimrc
      - file: {{ home }}/.vim/autoload/plug.vim
