from pathlib import Path

p = Path("src/session")

s = p.read_text()

if "network-init.sh" in s:
    raise SystemExit("Networking already installed.")

start_marker = 'if [ -e /sys/class/net/eth0 ];then'

if start_marker not in s:
    raise SystemExit("Original network block not found.")

start = s.index(start_marker)

end = s.index("\nfi", start) + len("\nfi")

network = '''
echo "[Velocity] Initializing internet"

/bin/bash /run/kinetix/network-init.sh || \
echo "[Network] Initialization failed"

if [ ! -s /etc/pki/tls/certs/ca-bundle.crt ]; then
    export SSL_CERT_FILE=/run/kinetix/certificates/ca-certificates.crt
fi
'''

s = s[:start] + network + s[end:]

marker = "asplayer python3 -B local.py &"

if marker not in s:
    raise SystemExit("Local service launcher not found.")

s = s.replace(
    marker,
    marker + '''

asplayer python3 -B network-test.py &
''',
    1
)

p.write_text(s)

print("KinetiX networking service installed.")
