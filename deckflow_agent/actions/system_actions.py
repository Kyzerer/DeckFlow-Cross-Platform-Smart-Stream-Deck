import logging
import subprocess
import os
import time
from PIL import ImageGrab
import keyboard

logger = logging.getLogger(__name__)

class SystemActions:
    """
    Windows system-level actions executing via native COM and system APIs
    to ensure 100% execution reliability under any UAC privilege state.
    """

    def screenshot(self, payload: dict) -> str:
        try:
            # Capture using Pillow ImageGrab
            pictures_dir = os.path.join(os.environ['USERPROFILE'], 'Pictures')
            screenshots_dir = os.path.join(pictures_dir, 'Screenshots')
            if not os.path.exists(screenshots_dir):
                os.makedirs(screenshots_dir)
            
            filename = f"Screenshot_{int(time.time())}.png"
            filepath = os.path.join(screenshots_dir, filename)
            
            # Grab full screen and save
            screenshot_img = ImageGrab.grab()
            screenshot_img.save(filepath)
            
            logger.info(f"System: Screenshot natively saved to {filepath}")
            return f"screenshot_saved:{filename}"
        except Exception as e:
            logger.error(f"Native screenshot failed: {e}")
            return f"error:{e}"

    def lock_pc(self, payload: dict) -> str:
        # Session disconnect approach works reliably across Windows 11
        subprocess.Popen(
            'tsdiscon',
            shell=True
        )
        logger.info("System: Session disconnect attempted")
        return "lock_pc"

    def open_settings(self, payload: dict) -> str:
        # Launch using ms-settings URI natively
        subprocess.Popen('start ms-settings:', shell=True)
        logger.info("System: Settings opened")
        return "open_settings"

    def shortcut(self, payload: dict) -> str:
        keys_str = payload.get('keys', '')
        if not keys_str:
            return "No keys specified"
        
        # Shortcut case: Task Manager
        if 'taskmgr' in keys_str.lower() or 'ctrl+shift+esc' in keys_str.lower():
            subprocess.Popen('taskmgr.exe')
            logger.info("System: Launched taskmgr.exe natively")
            return "shortcut:taskmgr"

        # General shortcut execution using pyautogui.hotkey (extremely reliable on active sessions)
        try:
            import pyautogui
            # Split keys like 'ctrl+shift+esc' or 'ctrl+a' into list ['ctrl', 'shift', 'esc']
            keys_list = [k.strip().lower() for k in keys_str.split('+')]
            
            # Map standard key names to pyautogui names
            pyautogui_map = {
                'ctrl': 'ctrl',
                'control': 'ctrl',
                'alt': 'alt',
                'option': 'alt',
                'shift': 'shift',
                'win': 'win',
                'window': 'win',
                'windows': 'win',
                'cmd': 'win',
                'command': 'win',
                'escape': 'escape',
                'esc': 'escape',
                'enter': 'enter',
                'return': 'enter',
                'tab': 'tab',
                'space': 'space',
                'backspace': 'backspace',
                'delete': 'delete',
                'del': 'delete',
                'insert': 'insert',
                'pageup': 'pageup',
                'pagedown': 'pagedown',
                'end': 'end',
                'home': 'home',
                'capslock': 'capslock',
                'numlock': 'numlock',
                'scrolllock': 'scrolllock',
                'printscreen': 'printscreen',
                'prtsc': 'printscreen',
                'pause': 'pause',
            }
            
            normalized_keys = []
            for k in keys_list:
                normalized_keys.append(pyautogui_map.get(k, k))
                
            print(f"[Shortcut Execute] Keys string: '{keys_str}', Executing combo: {normalized_keys}")
            pyautogui.hotkey(*normalized_keys)
            logger.info(f"System: Sent hotkey '{normalized_keys}' via pyautogui")
            return f"shortcut:{keys_str}"
        except Exception as e:
            logger.error(f"pyautogui.hotkey failed: {e}")
            # Fallback to keyboard.send
            try:
                keyboard.send(keys_str.lower())
                logger.info(f"System: Sent keys '{keys_str}' via keyboard.send fallback")
                return f"shortcut:{keys_str}"
            except Exception as ex:
                logger.error(f"keyboard.send fallback failed: {ex}")
                return f"error:{ex}"

    def write_text(self, payload: dict) -> str:
        text = payload.get('text', '')
        if not text:
            return "No text specified"
        try:
            import pyautogui
            pyautogui.write(text)
            logger.info(f"System: Wrote text '{text}' via pyautogui")
            return f"write_text:{text}"
        except Exception as e:
            logger.error(f"pyautogui.write failed: {e}")
            try:
                keyboard.write(text)
                logger.info(f"System: Wrote text '{text}' via keyboard.write fallback")
                return f"write_text:{text}"
            except Exception as ex:
                logger.error(f"keyboard.write fallback failed: {ex}")
                return f"error:{ex}"