{% from 'localhub/settings.jinja' import localhub %}
{% set home = localhub.home %}
{% set user = localhub.user %}
# localhub.appvm — runs in the AppVM (ansible-ctl).
#
# /home is persistent in an AppVM. Each file is created only if missing and
# never overwritten:
#   ~/.ssh/id_ed25519      controller key, no passphrase (ssh-copy-id it to hosts)
#   ~/.ansible/vault-pass  random Vault password; keep a copy in your password store
#   ~/backups/             destination for the localhub backup-pull.yml playbook
# The localhub repo itself is copied in by hand (qvm-copy from dev, git init).

{{ home }}/.ssh:
  file.directory:
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0700'

localhub-ssh-key:
  cmd.run:
    - name: ssh-keygen -q -t ed25519 -N '' -C '{{ localhub.appvm }}' -f {{ home }}/.ssh/id_ed25519
    - runas: {{ user }}
    - creates: {{ home }}/.ssh/id_ed25519
    - require:
      - file: {{ home }}/.ssh

{{ home }}/.ansible:
  file.directory:
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0700'

localhub-vault-pass:
  cmd.run:
    - name: umask 077 && head -c 32 /dev/urandom | base64 > {{ home }}/.ansible/vault-pass
    - runas: {{ user }}
    - creates: {{ home }}/.ansible/vault-pass
    - require:
      - file: {{ home }}/.ansible

{{ home }}/.ansible/vault-pass:
  file.managed:
    - replace: False
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0600'
    - require:
      - cmd: localhub-vault-pass

{{ home }}/backups:
  file.directory:
    - user: {{ user }}
    - group: {{ user }}
    - mode: '0700'
