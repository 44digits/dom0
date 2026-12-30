#!/usr/bin/python3
#
# randomChars.py [punctuation]
#
# print rows of random characters, suitable for passwords
# the optional argument replaces the default set of punctuation

import secrets
import string
import sys

ROWS = 10
LINE_LENGTH = 80

punctuation = sys.argv[1] if len(sys.argv) >= 2 else string.punctuation

# letters and digits are repeated so punctuation doesn't dominate
chars = (string.ascii_letters + string.digits) * 5 + punctuation

print("randomChars.py")
print("123456789-" * 5)
for _ in range(ROWS):
    print("".join(secrets.choice(chars) for _ in range(LINE_LENGTH)))
print()
