import asyncio
import json
import logging

import websockets
from websockets.server import WebSocketServerProtocol

from actions.action_handler import ActionHandler
from manager.button_store import ButtonStore

logger = logging.getLogger(__name__)


class WebSocketServer:
    def __init__(self, host: str, port: int, store: ButtonStore):
        self.host = host
        self.port = port
        self.store = store
        self.connected_clients: set[WebSocketServerProtocol] = set()
        self.action_handler = ActionHandler(server=self)
        self.last_client_address: str | None = None
        self.last_action: str | None = None
        self.user_display_name = None
        self.user_photo_url = None
        self.user_photo_base64 = None
        self.main_window = None
        self.phone_device_name = "No Device Connected"
        self.phone_ip_address = "N/A"
        self.phone_battery_percentage = "N/A"
        self.desktop_authenticated = False
        self.desktop_user_uid = None

    async def handler(self, websocket: WebSocketServerProtocol):
        client_address = websocket.remote_address
        logger.info("Client connected: %s", client_address)
        self.connected_clients.add(websocket)
        self.last_client_address = self._format_client_address(client_address)

        await self._send_button_config(websocket)

        try:
            async for message in websocket:
                await self._process_message(websocket, message)
        except websockets.exceptions.ConnectionClosedOK:
            logger.info("Client disconnected: %s", client_address)
        except websockets.exceptions.ConnectionClosedError as exc:
            logger.warning("Connection error: %s", exc)
        finally:
            self.connected_clients.discard(websocket)
            # If only 1 client remains (which is the Windows dashboard), reset phone status
            if len(self.connected_clients) <= 1:
                self.phone_device_name = "No Device Connected"
                self.phone_ip_address = "N/A"
                self.phone_battery_percentage = "N/A"
                await self.broadcast_device_status()

    async def _send_button_config(self, websocket: WebSocketServerProtocol):
        buttons = self.store.to_json_payload()
        active_profile = self.store.get_active_profile()
        profiles = self.store.get_all_profiles()
        payload = json.dumps({
            "type": "button_config",
            "buttons": buttons,
            "active_profile": active_profile,
            "profiles": profiles,
            "device_status": {
                "deviceName": getattr(self, "phone_device_name", "No Device Connected"),
                "batteryLevel": getattr(self, "phone_battery_percentage", "N/A"),
                "deviceIp": getattr(self, "phone_ip_address", "N/A"),
            }
        })
        await websocket.send(payload)
        logger.info("Sent %s buttons to client (Active Profile: %s, Profiles: %s).", len(buttons), active_profile, len(profiles))

    async def broadcast_device_status(self):
        if not self.connected_clients:
            return
        payload = json.dumps({
            "type": "device_status",
            "deviceName": self.phone_device_name,
            "batteryLevel": self.phone_battery_percentage,
            "deviceIp": self.phone_ip_address,
        })
        for client in self.connected_clients.copy():
            try:
                await client.send(payload)
            except Exception:
                pass
        logger.info("Device status broadcasted to all clients: %s", payload)

    async def push_config_to_all(self):
        if not self.connected_clients:
            return
        buttons = self.store.to_json_payload()
        active_profile = self.store.get_active_profile()
        profiles = self.store.get_all_profiles()
        payload = json.dumps({
            "type": "button_config",
            "buttons": buttons,
            "active_profile": active_profile,
            "profiles": profiles,
        })
        for client in self.connected_clients.copy():
            try:
                await client.send(payload)
            except Exception:
                logger.exception("Failed to push config to client.")
        logger.info("Config pushed to all connected clients.")

    async def send_to_client(self, websocket: WebSocketServerProtocol, payload_dict: dict):
        try:
            await websocket.send(json.dumps(payload_dict))
        except Exception:
            logger.exception("Failed to send message to client.")

    async def broadcast_desktop_auth_state(self):
        if not self.connected_clients:
            return
        payload = json.dumps({
            "type": "desktop_auth_state",
            "authenticated": self.desktop_authenticated,
            "uid": self.desktop_user_uid,
            "displayName": self.user_display_name,
            "photoBase64": self.user_photo_base64
        })
        for client in self.connected_clients.copy():
            try:
                await client.send(payload)
            except Exception:
                pass
        logger.info("[AUTH] desktop_auth_state broadcasted to all connected clients.")

    async def _process_message(self, websocket, raw: str):
        try:
            data = json.loads(raw)
            action = data.get("action")
            payload = data.get("payload", {})
            print("[AUTH-HANDSHAKE] >>> REQUEST RECEIVED")
            print(f"[AUTH-HANDSHAKE] action = {action}")

            if action is None:
                await websocket.send(
                    json.dumps({"status": "error", "message": "Missing 'action' field"})
                )
                return

            loop = asyncio.get_event_loop()
            result = await loop.run_in_executor(
                None, self.action_handler.handle, action, payload, loop, websocket
            )
            self.last_action = action

            await websocket.send(
                json.dumps({"status": "ok", "action": action, "result": result})
            )
        except json.JSONDecodeError:
            await websocket.send(
                json.dumps({"status": "error", "message": "Invalid JSON"})
            )

    async def broadcast_system_stats(self):
        import psutil
        import random
        while True:
            await asyncio.sleep(2)
            if self.connected_clients:
                try:
                    cpu = psutil.cpu_percent() / 100.0
                    ram = psutil.virtual_memory().percent / 100.0
                    
                    # 1. Fetch Temperature (Multi-level sensors/WMI/dynamic estimation fallback)
                    temp = None
                    try:
                        # Try psutil sensors first (Linux/macOS)
                        temps = psutil.sensors_temperatures()
                        if temps:
                            for name, entries in temps.items():
                                if entries:
                                    temp = int(entries[0].current)
                                    break
                    except Exception:
                        pass

                    if temp is None:
                        # Try WMI namespace (Windows)
                        try:
                            import wmi
                            w = wmi.WMI(namespace="root\\wmi")
                            temperature_info = w.MSAcpi_ThermalZoneTemperature()
                            if temperature_info:
                                temp = int(temperature_info[0].CurrentTemperature / 10.0 - 273.15)
                        except Exception:
                            pass

                    if temp is None or temp <= 0:
                        # Dynamic thermal estimation based on real CPU usage
                        # Idle ~38°C, load scaling up to 73°C
                        temp = int(38 + (cpu * 35) + random.randint(-2, 2))

                    # 2. Fetch Display Refresh Rate (FPS)
                    fps = 60
                    try:
                        import win32api
                        device = win32api.EnumDisplayDevices(None, 0)
                        settings = win32api.EnumDisplaySettings(device.DeviceName, -1)
                        fps = getattr(settings, 'DisplayFrequency', 60)
                    except Exception:
                        pass
                    
                    # Fluctuates slightly to simulate active frame drawing rate
                    fps = max(30, int(fps - random.randint(0, 3)))
                    
                    # Fetch laptop battery dynamically
                    battery = psutil.sensors_battery()
                    battery_percent = int(battery.percent) if battery else 100
                    
                    # Fetch laptop local network IP address dynamically
                    import socket
                    try:
                        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                        s.connect(("8.8.8.8", 80))
                        laptop_ip = s.getsockname()[0]
                        s.close()
                    except Exception:
                        laptop_ip = "127.0.0.1"
                    
                    payload = json.dumps({
                        "type": "system_stats",
                        "cpu": cpu,
                        "ram": ram,
                        "temp": temp,
                        "fps": fps,
                        "laptop_ip": laptop_ip,
                        "laptop_battery": f"{battery_percent}%",
                    })
                    for client in self.connected_clients.copy():
                        try:
                            await client.send(payload)
                        except Exception:
                            pass
                except Exception:
                    logger.exception("Failed to collect or broadcast system stats.")

    async def start(self):
        logger.info("DeckFlow Agent starting on ws://%s:%s", self.host, self.port)
        asyncio.create_task(self.broadcast_system_stats())
        async with websockets.serve(self.handler, self.host, self.port):
            await asyncio.Future()

    def is_client_connected(self) -> bool:
        return bool(self.connected_clients)

    def get_connected_client_count(self) -> int:
        return len(self.connected_clients)

    def get_status_snapshot(self) -> dict:
        return {
            "connected": self.is_client_connected(),
            "client_count": self.get_connected_client_count(),
            "last_client_address": self.last_client_address,
            "last_action": self.last_action,
            "port": self.port,
        }

    @staticmethod
    def _format_client_address(client_address) -> str | None:
        if not client_address:
            return None
        if isinstance(client_address, tuple) and len(client_address) >= 2:
            return f"{client_address[0]}:{client_address[1]}"
        return str(client_address)
