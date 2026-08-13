import logging
import ctypes

logger = logging.getLogger(__name__)

WM_APPCOMMAND = 0x0319
APPCOMMAND_VOLUME_MUTE = 8
APPCOMMAND_VOLUME_DOWN = 9
APPCOMMAND_VOLUME_UP = 10
APPCOMMAND_MEDIA_NEXTTRACK = 11
APPCOMMAND_MEDIA_PREVIOUSTRACK = 12
APPCOMMAND_MEDIA_PLAY_PAUSE = 14

class MediaActions:
    """
    Controls media playback and volume natively using Windows SendMessage API.
    Sends commands directly to the active foreground window to change volume
    by exact steps without multiplier glitches.
    """

    def play_pause(self, payload: dict) -> str:
        hwnd = ctypes.windll.user32.GetForegroundWindow() or 0xFFFF
        ctypes.windll.user32.SendMessageW(hwnd, WM_APPCOMMAND, hwnd, APPCOMMAND_MEDIA_PLAY_PAUSE << 16)
        logger.info("Media: Play/Pause natively triggered")
        return "play_pause"

    def next_track(self, payload: dict) -> str:
        hwnd = ctypes.windll.user32.GetForegroundWindow() or 0xFFFF
        ctypes.windll.user32.SendMessageW(hwnd, WM_APPCOMMAND, hwnd, APPCOMMAND_MEDIA_NEXTTRACK << 16)
        logger.info("Media: Next track natively triggered")
        return "next_track"

    def previous_track(self, payload: dict) -> str:
        hwnd = ctypes.windll.user32.GetForegroundWindow() or 0xFFFF
        ctypes.windll.user32.SendMessageW(hwnd, WM_APPCOMMAND, hwnd, APPCOMMAND_MEDIA_PREVIOUSTRACK << 16)
        logger.info("Media: Previous track natively triggered")
        return "previous_track"

    def volume_up(self, payload: dict) -> str:
        hwnd = ctypes.windll.user32.GetForegroundWindow() or 0xFFFF
        # Send once to increase volume by a precise 2% step
        ctypes.windll.user32.SendMessageW(hwnd, WM_APPCOMMAND, hwnd, APPCOMMAND_VOLUME_UP << 16)
        logger.info("Media: Volume up natively triggered")
        return "volume_up"

    def volume_down(self, payload: dict) -> str:
        hwnd = ctypes.windll.user32.GetForegroundWindow() or 0xFFFF
        # Send once to decrease volume by a precise 2% step
        ctypes.windll.user32.SendMessageW(hwnd, WM_APPCOMMAND, hwnd, APPCOMMAND_VOLUME_DOWN << 16)
        logger.info("Media: Volume down natively triggered")
        return "volume_down"

    def mute(self, payload: dict) -> str:
        hwnd = ctypes.windll.user32.GetForegroundWindow() or 0xFFFF
        ctypes.windll.user32.SendMessageW(hwnd, WM_APPCOMMAND, hwnd, APPCOMMAND_VOLUME_MUTE << 16)
        logger.info("Media: Mute natively triggered")
        return "mute"