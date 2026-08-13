import customtkinter as ctk

from manager.ui.components.toast_manager import UIToastNotification
from manager.ui.pages.buttons_page import ButtonsPage
from manager.ui.pages.dashboard_page import DashboardPage
from manager.ui.pages.settings_page import SettingsPage
from manager.ui.sidebar import Sidebar
from manager.ui.theme import AppTheme


class DeckFlowMainWindow(ctk.CTk):
    def __init__(self, async_loop, store, ws_server, on_close_callback=None):
        super().__init__()
        self.loop = async_loop
        self.store = store
        self.ws = ws_server
        self.on_close_callback = on_close_callback
        self._pages = {}
        self._current_page = None

        AppTheme.apply_global_theme()
        self.title("DeckFlow Agent")
        
        import os
        icon_path = os.path.join(os.path.dirname(__file__), "icon.ico")
        if os.path.exists(icon_path):
            try:
                self.iconbitmap(icon_path)
            except Exception:
                pass
                
        self.geometry("1320x820")
        self.minsize(1120, 720)
        self.configure(fg_color=AppTheme.BACKGROUND)
        self.grid_columnconfigure(1, weight=1)
        self.grid_rowconfigure(0, weight=1)

        self.sidebar = Sidebar(self, on_nav=self.show_page, port=self.ws.port)
        self.sidebar.grid(row=0, column=0, sticky="nsw")

        self.content = ctk.CTkFrame(self, fg_color="transparent")
        self.content.grid(row=0, column=1, sticky="nsew", padx=(16, 20), pady=20)
        self.content.grid_rowconfigure(0, weight=1)
        self.content.grid_columnconfigure(0, weight=1)

        self.protocol("WM_DELETE_WINDOW", self._handle_close)
        self.bind("<Control-n>", lambda _e: self._open_new_button_dialog())
        self.show_page("dashboard")
        self._poll_status()
        self.withdraw()

    def show_page(self, page_key: str):
        if self._current_page and self._current_page in self._pages:
            self._pages[self._current_page].grid_forget()

        if page_key not in self._pages:
            self._pages[page_key] = self._create_page(page_key)
            self._pages[page_key].grid(row=0, column=0, sticky="nsew")
        else:
            self._pages[page_key].grid(row=0, column=0, sticky="nsew")

        page = self._pages[page_key]
        if page_key == "buttons" and hasattr(page, "refresh"):
            page.refresh()

        self._current_page = page_key
        self.sidebar.set_active(page_key)

    def _create_page(self, page_key: str):
        if page_key == "dashboard":
            return DashboardPage(self.content, self.loop, self.store, self.ws)
        if page_key == "buttons":
            return ButtonsPage(
                self.content,
                self.loop,
                self.store,
                self.ws,
                toast_callback=self.display_toast_notification,
            )
        if page_key == "settings":
            return SettingsPage(self.content)
        raise ValueError(f"Unknown page: {page_key}")

    def display_toast_notification(self, alert_message, state_variant="info", shelf_life_ms=3000):
        UIToastNotification(
            self,
            alert_message,
            notification_type=state_variant,
            display_duration_ms=shelf_life_ms,
        )

    def _open_new_button_dialog(self):
        self.show_page("buttons")
        page = self._pages.get("buttons")
        if page:
            page._create_button()

    def _poll_status(self):
        snapshot = self.ws.get_status_snapshot()
        detail = snapshot["last_client_address"] or f"WebSocket :{snapshot['port']}"
        self.sidebar.update_status(snapshot["connected"], snapshot["client_count"], detail)
        
        # Sync profile to sidebar from websocket server memory state
        self.sidebar.update_profile(self.ws.user_display_name, self.ws.user_photo_base64)
        
        self.after(1500, self._poll_status)

    def _handle_close(self):
        if self.on_close_callback:
            self.on_close_callback()
        else:
            self.withdraw()
