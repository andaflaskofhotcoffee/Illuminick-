# © 2027 Nicholas Kennard. All rights reserved. This tool is the exclusive intellectual property of Nicholas Kennard. Unauthorised use, reproduction, or distribution of this tool, in whole or in part, is strictly prohibited without the express written consent of Nicholas Kennard.
# Mends a private key whose line breaks were lost when it was pasted. Says what is wrong in words, and never prints any of the key.
import re, sys
p = sys.argv[1]
s = open(p).read().replace('\\n', '\n').strip().strip('"\'')
def bad(m): print('::error::NETNERD_SSH_KEY ' + m); sys.exit(1)
if s.startswith(('ssh-', 'ecdsa-')): bad('holds the public key. It needs the private key, which starts with BEGIN.')
if s.startswith('PuTTY'): bad('is in PuTTY format. It needs the plain private key from cPanel, which starts with BEGIN.')
if 'PUBLIC KEY' in s: bad('holds the public key. It needs the private key.')
# dashes changed by an editor, or the first and last lines left off
s = re.sub(r'[\u2010-\u2015\u2212-]+ *(BEGIN|END) ([A-Z ]*PRIVATE KEY) *[\u2010-\u2015\u2212-]+', r'-----\1 \2-----', s)
if 'BEGIN' not in s and 'END' not in s:
    t = re.sub(r'\s+', '', s)
    kind = 'RSA PRIVATE KEY' if t.startswith('MII') else 'OPENSSH PRIVATE KEY' if t.startswith('b3BlbnNzaC1rZXkt') else ''
    if kind and len(t) > 800: s = f'-----BEGIN {kind}-----\n{t}\n-----END {kind}-----'
    else:
        size = 'very short (under 100 characters)' if len(t) < 100 else 'shorter than a key' if len(t) < 800 else 'about as long as a key'
        look = 'a key fingerprint' if re.match(r'(SHA256:|MD5:|([0-9a-f]{2}:){8})', t) else 'the encrypted middle of a key' if 'DEK-Info' in s else 'a file name or folder' if len(t) < 100 and re.search(r'[/.\\]|^id_|^github', t) else 'a block of key-like text' if re.fullmatch(r'[A-Za-z0-9+/=]+', t) else 'something else'
        bad(f'does not hold a private key. What is saved is {size}, on {len(s.splitlines())} line(s), and looks like {look}.')
b = re.search(r'-----BEGIN ([A-Z ]*PRIVATE KEY)-----', s)
if not b: bad('has no "-----BEGIN ... PRIVATE KEY-----" line. Copy the whole key, with its first and last lines.')
e = re.search(r'-----END ([A-Z ]*PRIVATE KEY)-----', s)
if not e: bad('has no "-----END ... PRIVATE KEY-----" line, so the end of the key is missing.')
body = s[b.end():e.start()]
head = ''
m = re.search(r'Proc-Type:\s*4,\s*ENCRYPTED\s+DEK-Info:\s*([A-Z0-9-]+),\s*([0-9A-Fa-f]+)', body)
if m: head = f'Proc-Type: 4,ENCRYPTED\nDEK-Info: {m[1]},{m[2]}\n\n'; body = body[m.end():]
body = re.sub(r'\s+', '', body)
if re.search(r'[^A-Za-z0-9+/=]', body): bad('has characters in it that do not belong in a key. Copy it again from cPanel.')
if len(body) % 4: bad('is missing some characters. Copy it again from cPanel.')
open(p, 'w').write(f'-----BEGIN {b[1]}-----\n{head}' + '\n'.join(re.findall('.{1,64}', body)) + f'\n-----END {b[1]}-----\n')
