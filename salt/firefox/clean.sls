{% from 'firefox/settings.jinja' import firefox %}
# firefox.clean — runs in a disposable template (an AppVM such as
# fedora-disp): installs the policies that browserLaunch uses to start Firefox
# without extensions, for banking.
#
# /usr/local is persistent in the AppVM and its disposables inherit it. The
# policies are the ones in firefox/init.sls, without the extensions. The
# AppVM's template needs the firefox state.

/usr/local/share/firefox/policies-clean.json:
  file.managed:
    - source: salt://firefox/files/policies.json.jinja
    - template: jinja
    - context:
        extensions: {}
        search_engine: {{ firefox.search_engine | json }}
    - user: root
    - group: root
    - mode: '0644'
    - makedirs: True
