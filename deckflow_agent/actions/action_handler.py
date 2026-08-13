import logging
import asyncio
import threading
from actions.media_actions import MediaActions
from actions.system_actions import SystemActions
from actions.app_actions import AppActions

logger = logging.getLogger(__name__)


class ActionHandler:
    """
    Routes incoming action strings to the correct handler class.

    WHY SEPARATE HANDLER CLASSES:
    Putting all actions in one file would make it 500+ lines quickly.
    Splitting by category (media, system, apps) means each file stays
    focused and easy to extend.
    """

    def __init__(self, server=None):
        self.server = server
        self.media = MediaActions()
        self.system = SystemActions()
        self.apps = AppActions()
        self._thread_local = threading.local()

        # Dispatch table — maps action string to handler method.
        self._handlers = {
            # Media
            "media_play_pause": self.media.play_pause,
            "media_next": self.media.next_track,
            "media_previous": self.media.previous_track,
            # Volume
            "volume_up": self.media.volume_up,
            "volume_down": self.media.volume_down,
            "volume_mute": self.media.mute,
            # System
            "screenshot": self.system.screenshot,
            "lock_pc": self.system.lock_pc,
            "shortcut": self.system.shortcut,
            "open_settings": self.system.open_settings,
            "text_macro": self.system.write_text,
            # Apps
            "open_app": self.apps.open_app,
            # Sync Actions
            "add_button": self.add_button,
            "update_button": self.update_button,
            "delete_button": self.delete_button,
            "switch_profile": self.switch_profile,
            "extract_icon": self.extract_icon,
            "rename_profile": self.rename_profile,
            "delete_profile": self.delete_profile,
            "desktop_auth_state": self.desktop_auth_state,
            "mobile_auth_state": self.mobile_auth_state,
            "get_desktop_auth_state": self.get_desktop_auth_state,
            "update_device_status": self.update_device_status,
        }

    @property
    def current_loop(self):
        return getattr(self._thread_local, 'loop', None)

    @property
    def current_websocket(self):
        return getattr(self._thread_local, 'websocket', None)

    def handle(self, action: str, payload: dict, loop=None, websocket=None) -> str:
        self._thread_local.loop = loop
        self._thread_local.websocket = websocket
        
        # Determine if the message comes from the local machine (Windows Dashboard client)
        is_local = False
        if websocket:
            addr = websocket.remote_address
            if addr and (addr[0] == '127.0.0.1' or addr[0] == 'localhost' or addr[0] == '::1'):
                is_local = True

        # Account matching guard for mobile requests:
        # Skip validation for updates/handshakes (desktop_auth_state, mobile_auth_state, get_desktop_auth_state, update_device_status)
        if not is_local and action not in ["desktop_auth_state", "mobile_auth_state", "get_desktop_auth_state", "update_device_status"]:
            phone_uid = getattr(websocket, 'user_uid', None)
            desktop_uid = self.server.desktop_user_uid
            desktop_auth = self.server.desktop_authenticated
            
            if not desktop_auth or not phone_uid or not desktop_uid or phone_uid != desktop_uid:
                logger.warning(
                    f"[AUTH] Ignored action '{action}' from mobile client: "
                    f"Account mismatch or unauthenticated (Mobile: {phone_uid}, PC: {desktop_uid})"
                )
                return "error: account mismatch"

        handler = self._handlers.get(action)
        if handler is None:
            logger.warning(f"Unknown action: {action}")
            return f"Unknown action: {action}"
        try:
            import inspect
            sig = inspect.signature(handler)
            kwargs = {}
            if 'loop' in sig.parameters:
                kwargs['loop'] = loop
            if 'websocket' in sig.parameters:
                kwargs['websocket'] = websocket
            return handler(payload, **kwargs)
        except Exception as e:
            logger.error(f"Action '{action}' failed: {e}")
            return f"Error: {e}"

    def _trigger_broadcast(self):
        if self.server and self.current_loop:
            asyncio.run_coroutine_threadsafe(
                self.server.push_config_to_all(),
                self.current_loop
            )

    def add_button(self, payload: dict) -> str:
        if not self.server:
            return "error: server not initialized"
        self.server.store.add(payload)
        self._trigger_broadcast()
        return "ok"

    def update_button(self, payload: dict) -> str:
        if not self.server:
            return "error: server not initialized"
        self.server.store.update(payload)
        self._trigger_broadcast()
        return "ok"

    def delete_button(self, payload: dict) -> str:
        if not self.server:
            return "error: server not initialized"
        button_id = payload.get("id")
        if button_id:
            self.server.store.delete(button_id)
            self._trigger_broadcast()
            return "ok"
        return "error: missing button id"

    def switch_profile(self, payload: dict) -> str:
        if not self.server:
            return "error: server not initialized"
        profile = payload.get("profile")
        if profile:
            self.server.store.set_active_profile(profile)
            self._trigger_broadcast()
            return "ok"
        return "error: missing profile"

    def extract_icon(self, payload: dict) -> str:
        from manager.icon_extractor import extract_icon_from_exe
        exe_path = payload.get("exe_path")
        if exe_path:
            exe_path = exe_path.replace('"', '').replace("'", "").strip()
            icon_b64 = extract_icon_from_exe(exe_path)
            return icon_b64 or ""
        return ""

    def rename_profile(self, payload: dict) -> str:
        if not self.server:
            return "error: server not initialized"
        old_name = payload.get("old_name")
        new_name = payload.get("new_name")
        if old_name and new_name:
            self.server.store.rename_profile(old_name, new_name)
            self._trigger_broadcast()
            return "ok"
        return "error: missing old_name or new_name"

    def delete_profile(self, payload: dict) -> str:
        if not self.server:
            return "error: server not initialized"
        profile = payload.get("profile")
        if profile:
            # Don't delete presets
            if profile in ["default", "Streaming", "Gaming", "Video Editing"]:
                return "error: cannot delete preset layouts"
            self.server.store.delete_profile(profile)
            self._trigger_broadcast()
            return "ok"
        return "error: missing profile"

    def desktop_auth_state(self, payload: dict, loop=None) -> str:
        if not self.server:
            return "error: server not initialized"
        
        authenticated = payload.get("authenticated", False)
        uid = payload.get("uid") if authenticated else None
        display_name = payload.get("displayName") if authenticated else None
        photo_base64 = payload.get("photoBase64") if authenticated else None
        
        self.server.desktop_authenticated = authenticated
        self.server.desktop_user_uid = uid
        self.server.user_display_name = display_name
        self.server.user_photo_base64 = photo_base64
        
        print("[AUTH-HANDSHAKE] Desktop authentication registered")
        print(f"[AUTH-HANDSHAKE] Desktop authenticated: {authenticated}")
        print(f"[AUTH-HANDSHAKE] Desktop UID: {uid}")
        
        # Update agent GUI sidebar immediately
        if self.server.main_window:
            self.server.main_window.sidebar.update_profile(display_name, photo_base64)
            
        # Broadcast the updated auth state to all connected clients immediately
        lp = loop or self.current_loop
        if lp:
            asyncio.run_coroutine_threadsafe(
                self.server.broadcast_desktop_auth_state(),
                lp
            )
            
        return "ok"

    def mobile_auth_state(self, payload: dict) -> str:
        uid = payload.get("uid")
        if self.current_websocket:
            self.current_websocket.user_uid = uid
            logger.info("[AUTH] Mobile authentication update received. Associated user_uid=%s with connection", uid)
        return "ok"

    def get_desktop_auth_state(self, payload: dict, loop=None, websocket=None) -> str:
        if not self.server:
            return "error: server not initialized"
        
        print("[AUTH-HANDSHAKE] get_desktop_auth_state RECEIVED")
        print(f"[AUTH-HANDSHAKE] desktop_user_uid={self.server.desktop_user_uid}")
        print(f"[AUTH-HANDSHAKE] desktop_authenticated={self.server.desktop_authenticated}")
        
        response = {
            "type": "desktop_auth_state",
            "authenticated": self.server.desktop_authenticated,
            "uid": self.server.desktop_user_uid,
            "displayName": self.server.user_display_name,
            "photoBase64": self.server.user_photo_base64
        }
        
        ws = websocket or self.current_websocket
        lp = loop or self.current_loop
        
        if ws and lp:
            print(f"[AUTH-HANDSHAKE] Sending desktop_auth_state authenticated={self.server.desktop_authenticated}")
            future = asyncio.run_coroutine_threadsafe(
                self.server.send_to_client(ws, response),
                lp
            )
            try:
                future.result(timeout=2)
                print("[AUTH-HANDSHAKE] desktop_auth_state SENT to requesting client")
            except Exception as e:
                print(f"[AUTH-HANDSHAKE] Failed to send desktop_auth_state: {e}")
        else:
            print(f"[AUTH-HANDSHAKE] Cannot send: websocket={self.current_websocket}, loop={self.current_loop}")
        return "ok"

    def update_device_status(self, payload: dict) -> str:
        if not self.server:
            return "error: server not initialized"
        self.server.phone_device_name = payload.get("deviceName", "Unknown Phone")
        self.server.phone_battery_percentage = payload.get("batteryLevel", "N/A")
        self.server.phone_ip_address = payload.get("deviceIp", "N/A")
        
        logger.info(
            f"Device status updated: device={self.server.phone_device_name}, "
            f"battery={self.server.phone_battery_percentage}, ip={self.server.phone_ip_address}"
        )
        
        # Broadcast the new status to all connected clients (like the Windows dashboard)
        if self.current_loop:
            asyncio.run_coroutine_threadsafe(
                self.server.broadcast_device_status(),
                self.current_loop
            )
        return "ok"