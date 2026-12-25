{% set home = '/home/user' %}
{% set user = 'user' %}
# dotfiles.tmux — runs in an AppVM that has tmux installed.
#
# Not a qube of its own: shared tmux config, included from the state of each
# qube that wants it. Installs ~/.tmux.conf from salt/dotfiles/files. /home is
# persistent in an AppVM; the file is kept in step with this repo, so edit it
# here, not in the qube.

{{ home }}/.tmux.conf:
  file.managed:
    - source: salt://dotfiles/files/_tmux.conf
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0644'
