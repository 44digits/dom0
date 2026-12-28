# VM utilities: shell scripts into /usr/local/bin.
# In Qubes an AppVM's /usr/local is its own persistent storage and is NOT
# inherited from the template, so target AppVMs with this formula.
utils-bin:
  file.recurse:
    - name: /usr/local/bin
    - source: salt://utils/files/bin
    - file_mode: '0755'
    - dir_mode: '0755'
