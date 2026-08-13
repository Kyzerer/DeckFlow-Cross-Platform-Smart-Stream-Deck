import logging
import subprocess
import os

logger = logging.getLogger(__name__)


class AppActions:
    """
    Launches applications using the full exe path provided by the
    desktop button config. No more hardcoded app_map — the user
    browses for the exe themselves in the Button Manager.
    """

    def open_app(self, payload: dict) -> str:
        exe_path = payload.get('exe_path', '')
        app = payload.get('app', '')

        if not exe_path and app:
            app_lower = app.lower().strip()
            if app_lower == 'chrome':
                # Try common Chrome paths first, then fallback to start cmd
                paths = [
                    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
                    r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
                ]
                for p in paths:
                    if os.path.exists(p):
                        exe_path = p
                        break
                if not exe_path:
                    subprocess.Popen('start chrome', shell=True)
                    logger.info("Launched: Chrome (fallback)")
                    return "launched:chrome"
            elif app_lower == 'explorer':
                subprocess.Popen('explorer.exe', shell=True)
                logger.info("Launched: File Explorer")
                return "launched:explorer"
            else:
                # Dynamic Windows start fallback for any user app name input (e.g. spotify, calc, notepad)
                try:
                    subprocess.Popen(f'start {app_lower}', shell=True)
                    logger.info(f"Launched: {app_lower} via Windows start fallback")
                    return f"launched:{app_lower}"
                except Exception as e:
                    logger.warning(f"open_app generic fallback failed: {e}")

        if not exe_path:
            logger.warning("open_app: no exe_path in payload")
            return "error: no exe_path"

        if not os.path.exists(exe_path):
            logger.warning(f"open_app: exe not found: {exe_path}")
            return f"error: not found: {exe_path}"

        subprocess.Popen(
            [exe_path],
            shell=False,
            creationflags=subprocess.DETACHED_PROCESS
        )
        logger.info(f"Launched: {exe_path}")
        return f"launched:{os.path.basename(exe_path)}"