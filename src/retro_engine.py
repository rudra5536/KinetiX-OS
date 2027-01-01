import json
import ctypes as C
import struct
import threading
import time
from pathlib import Path

UINT = C.c_uint
INT = C.c_int
BOOL = C.c_bool
VOID = C.c_void_p
SIZE = C.c_size_t

ENV = C.CFUNCTYPE(
    BOOL, UINT, VOID
)

VIDEO = C.CFUNCTYPE(
    None, VOID, UINT, UINT, SIZE
)

AUDIO = C.CFUNCTYPE(
    None, C.c_int16, C.c_int16
)

BATCH = C.CFUNCTYPE(
    SIZE, VOID, SIZE
)

POLL = C.CFUNCTYPE(None)

INPUT = C.CFUNCTYPE(
    C.c_int16,
    UINT, UINT, UINT, UINT
)


class Geometry(C.Structure):
    _fields_ = [
        ("base_width", UINT),
        ("base_height", UINT),
        ("max_width", UINT),
        ("max_height", UINT),
        ("aspect_ratio", C.c_float)
    ]


class Timing(C.Structure):
    _fields_ = [
        ("fps", C.c_double),
        ("sample_rate", C.c_double)
    ]


class AVInfo(C.Structure):
    _fields_ = [
        ("geometry", Geometry),
        ("timing", Timing)
    ]


class Variable(C.Structure):
    _fields_ = [
        ("key", C.c_char_p),
        ("value", C.c_char_p)
    ]


class Engine:

    def __init__(self, path, game_id):

        self.core = C.CDLL(str(path))

        self.game_id = game_id

        self.running = True
        self.pixel_format = 0

        self.buttons = 0
        self.last_input = 0

        self.frame = None

        self.generated_frames = 0
        self.fps_started = time.monotonic()

        self.lock = threading.Lock()

        self.variables = {}

        directory = (
            Path.home() /
            ".kinetix-store" /
            "saves" /
            game_id
        )

        directory.mkdir(
            parents=True,
            exist_ok=True
        )

        self.directory = str(directory).encode()

        self.directory_pointer = C.c_char_p(
            self.directory
        )

        self.environment = ENV(self.environment_cb)
        self.video = VIDEO(self.video_cb)
        self.audio = AUDIO(lambda l, r: None)

        self.batch = BATCH(
            lambda data, frames: frames
        )

        self.poll = POLL(lambda: None)

        self.input = INPUT(self.input_cb)

        callbacks = [
            ("retro_set_environment", ENV, self.environment),
            ("retro_set_video_refresh", VIDEO, self.video),
            ("retro_set_audio_sample", AUDIO, self.audio),
            ("retro_set_audio_sample_batch", BATCH, self.batch),
            ("retro_set_input_poll", POLL, self.poll),
            ("retro_set_input_state", INPUT, self.input)
        ]

        for name, callback_type, callback in callbacks:

            function = getattr(self.core, name)

            function.argtypes = [callback_type]
            function.restype = None

            function(callback)

        self.core.retro_init.restype = None

        self.core.retro_load_game.argtypes = [
            VOID
        ]

        self.core.retro_load_game.restype = BOOL

        self.core.retro_run.restype = None
        self.core.retro_unload_game.restype = None
        self.core.retro_deinit.restype = None

        self.core.retro_init()

        if not self.core.retro_load_game(None):
            self.core.retro_deinit()
            raise RuntimeError(
                "Core rejected standalone launch"
            )

        av = AVInfo()

        self.core.retro_get_system_av_info.argtypes = [
            C.POINTER(AVInfo)
        ]

        self.core.retro_get_system_av_info.restype = None

        self.core.retro_get_system_av_info(
            C.byref(av)
        )

        fps = av.timing.fps

        self.fps = fps if 1 <= fps <= 120 else 60

        print(
            "[Runtime] Video:",
            av.geometry.base_width,
            av.geometry.base_height,
            flush=True
        )

        print(
            "[Runtime] Core FPS:",
            self.fps,
            flush=True
        )

    def environment_cb(self, cmd, data):

        if cmd == 7:
            self.running = False
            return True

        if cmd in (9, 30, 31):

            if not data:
                return False

            C.cast(
                data,
                C.POINTER(C.c_char_p)
            )[0] = self.directory

            return True

        if cmd == 10:

            value = C.cast(
                data,
                C.POINTER(INT)
            )[0]

            if value in (0, 1, 2):
                self.pixel_format = value
                return True

            return False

        if cmd == 15:

            var = C.cast(
                data,
                C.POINTER(Variable)
            ).contents

            if var.key in self.variables:
                var.value = self.variables[var.key]
                return True

            return False

        if cmd == 16:

            variables = C.cast(
                data,
                C.POINTER(Variable)
            )

            for i in range(256):

                if not variables[i].key:
                    break

                raw = variables[i].value or b""

                if b";" in raw:

                    default = raw.split(
                        b";", 1
                    )[1].strip().split(b"|")[0]

                    self.variables[
                        variables[i].key
                    ] = default

            return True

        if cmd == 17:

            C.cast(
                data,
                C.POINTER(BOOL)
            )[0] = False

            return True

        if cmd in (11, 18, 35):
            return True

        return False

    def input_cb(self, port, device, index, button):

        if port != 0 or (device & 255) != 1:
            return 0

        if time.monotonic() - self.last_input > 1:
            return 0

        if button >= 16:
            return 0

        return int(
            bool(self.buttons & (1 << button))
        )

    def set_buttons(self, mask):

        self.buttons = mask & 65535
        self.last_input = time.monotonic()

    def video_cb(self, data, width, height, pitch):

        if not data:
            return

        if data == C.c_void_p(-1).value:
            return

        if not 0 < width <= 2048:
            return

        if not 0 < height <= 2048:
            return

        bpp = 4 if self.pixel_format == 1 else 2

        row_size = width * bpp

        if pitch < row_size or pitch > 65536:
            return

        padding = (-row_size) % 4

        if pitch == row_size and not padding:

            pixels = C.string_at(
                data,
                row_size * height
            )

        else:

            rows = []

            for y in range(height):
                rows.append(
                    C.string_at(
                        data + y * pitch,
                        row_size
                    ) + bytes(padding)
                )

            pixels = b"".join(rows)

        masks = b""
        compression = 0

        if self.pixel_format == 2:

            compression = 3

            masks = struct.pack(
                "<III",
                0xF800,
                0x07E0,
                0x001F
            )

        offset = 54 + len(masks)

        header = struct.pack(
            "<2sIHHI",
            b"BM",
            offset + len(pixels),
            0,
            0,
            offset
        )

        dib = struct.pack(
            "<IiiHHIIiiII",
            40,
            width,
            -height,
            1,
            bpp * 8,
            compression,
            len(pixels),
            0,
            0,
            0,
            0
        )

        with self.lock:
            self.frame = header + dib + masks + pixels

        self.generated_frames += 1


    def run(self):

        interval = 1.0 / self.fps

        try:

            while self.running:

                started = time.monotonic()

                self.core.retro_run()

                sample_time = time.monotonic()

                sample_length = (
                    sample_time - self.fps_started
                )

                if sample_length >= 1.0:

                    measured = round(
                        self.generated_frames /
                        sample_length,
                        1
                    )

                    try:

                        target = Path(
                            "/run/runtime/kx-core-fps.json"
                        )

                        temp = target.with_suffix(".tmp")

                        temp.write_text(
                            json.dumps({
                                "fps": measured,
                                "time": sample_time
                            })
                        )

                        temp.replace(target)

                    except OSError:
                        pass

                    self.generated_frames = 0
                    self.fps_started = sample_time


                elapsed = time.monotonic() - started

                if elapsed < interval:
                    time.sleep(interval - elapsed)

        finally:

            self.core.retro_unload_game()
            self.core.retro_deinit()

            print(
                "[Runtime] Core stopped",
                flush=True
            )
