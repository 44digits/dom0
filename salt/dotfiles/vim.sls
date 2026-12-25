{% set home = '/home/user' %}
{% set user = 'user' %}
# dotfiles.vim — runs in an AppVM that has vim or gvim installed.
#
# Not a qube of its own: shared vim/gvim config, included from the state of
# each qube that wants it (see gis.desktop). Installs ~/.vimrc and ~/.gvimrc
# from salt/dotfiles/files. /home is persistent in an AppVM; the files are
# kept in step with this repo, so edit them here, not in the qube.

{% for name in ['vimrc', 'gvimrc'] %}
{{ home }}/.{{ name }}:
  file.managed:
    - source: salt://dotfiles/files/_{{ name }}
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0644'
{% endfor %}
