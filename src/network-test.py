import socket
import ssl
import time
import json
import urllib.request
from pathlib import Path

STATUS = Path("/run/runtime/network.json")


def log(message):
    print("[Internet]", message, flush=True)


def save(data):
    temporary = STATUS.with_suffix(".tmp")
    temporary.write_text(json.dumps(data))
    temporary.replace(STATUS)


def test():

    result = {
        "online": False,
        "dns": False,
        "tcp": False,
        "https": False,
        "latency": None,
        "error": "",
        "checked": int(time.time())
    }

    log("Testing connectivity")

    try:
        address = socket.gethostbyname("example.com")

        result["dns"] = True

        log("DNS OK: " + address)

    except OSError as error:

        result["error"] = str(error)

        log("DNS FAILED: " + str(error))

    try:
        with socket.create_connection(
            ("1.1.1.1", 443),
            timeout=5
        ):
            result["tcp"] = True

        log("External TCP connection OK")

    except OSError as error:
        log("External TCP test failed: " + str(error))

    try:
        started = time.monotonic()

        context = ssl.create_default_context()

        request = urllib.request.Request(
            "https://example.com/",
            headers={
                "User-Agent": "KinetiX-Velocity/0.3"
            }
        )

        with urllib.request.urlopen(
            request,
            timeout=8,
            context=context
        ) as response:

            response.read(128)

            result["https"] = True
            result["online"] = True
            result["tcp"] = True
            result["dns"] = True

            result["latency"] = round(
                (time.monotonic() - started) * 1000
            )

            result["error"] = ""

            log("HTTPS OK")
            log("Request time: " +
                str(result["latency"]) + " ms")

    except Exception as error:

        result["error"] = str(error)

        log("HTTPS FAILED: " + str(error))

    save(result)

    if result["online"]:
        log("KINETIX IS ONLINE")
    else:
        log("Connectivity test unsuccessful")


while True:

    try:
        test()

    except Exception as error:
        log("Service error: " + str(error))

    time.sleep(120)
