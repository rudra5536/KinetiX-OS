import json
import time
import threading

from pathlib import Path
from http.server import BaseHTTPRequestHandler, HTTPServer

STATE = {
    "cpu": None,
    "ramUsed": None,
    "ramTotal": None,
    "ramPercent": None,
    "coreFps": None,
}

LOCK = threading.Lock()


def read_cpu():

    with open("/proc/stat") as file:
        values = list(
            map(
                int,
                file.readline().split()[1:9]
            )
        )

    if len(values) < 5:
        raise RuntimeError("Invalid CPU counters")

    idle = values[3] + values[4]
    total = sum(values)

    return idle, total


def read_memory():

    memory = {}

    with open("/proc/meminfo") as file:

        for line in file:

            parts = line.split()

            if len(parts) < 2:
                continue

            memory[parts[0].rstrip(":")] = int(
                parts[1]
            )

    total = memory["MemTotal"]
    available = memory["MemAvailable"]

    used = max(0, total - available)

    return {
        "ramUsed": round(used / 1024),
        "ramTotal": round(total / 1024),
        "ramPercent": round(
            used / total * 100,
            1
        )
    }


def read_core_fps():

    path = Path("/run/runtime/kx-core-fps.json")

    try:

        data = json.loads(path.read_text())

        age = time.monotonic() - data["time"]

        if 0 <= age < 3:
            return data["fps"]

    except (OSError, ValueError, KeyError, TypeError):
        pass

    return None


def monitor():

    previous = None

    while True:

        try:

            current = read_cpu()
            memory = read_memory()

            cpu = None

            if previous is not None:

                idle_delta = current[0] - previous[0]
                total_delta = current[1] - previous[1]

                if total_delta > 0:

                    cpu = round(
                        100 * (
                            1 - idle_delta / total_delta
                        ),
                        1
                    )

                    cpu = min(
                        100,
                        max(0, cpu)
                    )

            previous = current

            with LOCK:

                STATE.update(memory)

                STATE["cpu"] = cpu
                STATE["coreFps"] = read_core_fps()
                STATE["timestamp"] = time.time()

        except Exception as error:

            print(
                "[Performance] Sample failed:",
                str(error),
                flush=True
            )

        time.sleep(1)


class Handler(BaseHTTPRequestHandler):

    def log_message(self, *args):
        pass

    def do_GET(self):

        if self.path != "/metrics":
            self.send_error(404)
            return

        with LOCK:
            data = json.dumps(STATE).encode()

        self.send_response(200)

        self.send_header(
            "Content-Type",
            "application/json"
        )

        self.send_header(
            "Cache-Control",
            "no-store"
        )

        self.send_header(
            "Content-Length",
            str(len(data))
        )

        self.end_headers()

        try:
            self.wfile.write(data)
        except (BrokenPipeError, ConnectionResetError):
            pass


if __name__ == "__main__":

    threading.Thread(
        target=monitor,
        daemon=True
    ).start()

    print(
        "[Performance] Monitoring service started",
        flush=True
    )

    with HTTPServer(
        ("127.0.0.1", 47832),
        Handler
    ) as server:

        server.serve_forever()
