{% from 'work/settings.jinja' import work %}
{% from 'macros/vm.jinja' import install_utils, install_apps %}
{% set vm = work.appvms[grains['id']] %}
# work.appvm — runs in each AppVM in work.appvms (work and study).
#
# Includes the shared user setup (see userconfig), and installs the VM utilities
# and app menu entries listed for this qube in work.appvms. The packages they use
# are in the template. In work that includes startUp, which starts Claude Desktop,
# WorkFlowy and Workflowy MCP.

include:
  - userconfig

{{ install_utils(vm.utils) }}
{{ install_apps(grains['id'], vm.apps) }}
