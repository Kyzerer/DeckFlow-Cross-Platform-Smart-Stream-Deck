import threading
import logging
from PIL import Image, ImageDraw
import pystray
from pystray import MenuItem as item

logger = logging.getLogger(__name__)


def _create_default_icon() -> Image.Image:
    """Creates a simple colored square as the tray icon."""
    img = Image.new('RGB', (64, 64), color='#6C5CE7')
    draw = ImageDraw.Draw(img)
    draw.rectangle([16, 16, 48, 48], fill='white')
    return img


def _load_tray_icon() -> Image.Image:
    """Loads icon.ico if present, otherwise fallback to default."""
    import os
    icon_path = os.path.join(os.path.dirname(__file__), "ui", "icon.ico")
    if os.path.exists(icon_path):
        try:
            return Image.open(icon_path)
        except Exception:
            pass
    return _create_default_icon()


class TrayApp:
    """
    System tray icon for DeckFlow Agent.
    Runs in its own thread so it doesn't block the WebSocket server.
    """

    def __init__(self, on_open_manager, on_quit):
        self._on_open_manager = on_open_manager
        self._on_quit = on_quit
        self._icon = None

    def run(self):
        menu = pystray.Menu(
            item('Open Button Manager', self._open_manager, default=True),
            item('Quit DeckFlow Agent', self._quit),
        )
        self._icon = pystray.Icon(
            'DeckFlow',
            _load_tray_icon(),
            'DeckFlow Agent',
            menu,
        )
        logger.info("Tray icon started.")
        self._icon.run()

    def _open_manager(self, icon, item):
        threading.Thread(
            target=self._on_open_manager,
            daemon=True
        ).start()

    def _quit(self, icon, item):
        icon.stop()
        self._on_quit()