import logging
import threading
import asyncio

from config import HOST, LOG_LEVEL, PORT
from manager.button_store import ButtonStore
from manager.tray_app import TrayApp
from manager.ui.main_window import DeckFlowMainWindow
from server.websocket_server import WebSocketServer

logging.basicConfig(
    level=getattr(logging, LOG_LEVEL.upper(), logging.INFO),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

loop = None
main_window = None


def start_websocket_server(async_loop, server: WebSocketServer):
    asyncio.set_event_loop(async_loop)
    try:
        async_loop.run_until_complete(server.start())
    except Exception:
        logger.exception("WebSocket server thread crashed.")
        raise


def main():
    global loop
    global main_window

    import pyautogui
    pyautogui.FAILSAFE = False

    store = ButtonStore()
    ws_server = WebSocketServer(HOST, PORT, store)

    loop = asyncio.new_event_loop()

    import sys
    if "--headless" in sys.argv:
        logger.info("Starting DeckFlow server in headless mode...")
        asyncio.set_event_loop(loop)
        try:
            loop.run_until_complete(ws_server.start())
        except KeyboardInterrupt:
            logger.info("Server stopped.")
        except Exception:
            logger.exception("Server crashed.")
        return

    server_thread = threading.Thread(
        target=start_websocket_server,
        args=(loop, ws_server),
        daemon=True,
        name="deckflow-websocket",
    )
    server_thread.start()

    def open_manager():
        if main_window:
            main_window.after(0, lambda: (main_window.deiconify(), main_window.lift(), main_window.focus_force()))

    def shutdown():
        logger.info("DeckFlow agent shutting down.")
        if loop and loop.is_running():
            loop.call_soon_threadsafe(loop.stop)
        if main_window:
            main_window.after(0, main_window.destroy)

    tray_thread = threading.Thread(
        target=TrayApp(open_manager, shutdown).run,
        daemon=True,
        name="deckflow-tray",
    )
    tray_thread.start()

    main_window = DeckFlowMainWindow(
        async_loop=loop,
        store=store,
        ws_server=ws_server,
        on_close_callback=lambda: main_window.withdraw(),
    )
    ws_server.main_window = main_window
    main_window.mainloop()


if __name__ == "__main__":
    main()
