from datetime import datetime
import socket

import customtkinter as ctk

from manager.ui.theme import COLORS, FONTS


class DashboardPage(ctk.CTkFrame):
    def __init__(self, parent, async_loop, db_store, ws_server):
        super().__init__(parent, fg_color="transparent")
        self.loop = async_loop
        self.db = db_store
        self.ws = ws_server
        self._button_count = None
        self._device_count = None
        self._status_value = None
        self._endpoint_value = None
        self._last_action_value = None
        self._activity_box = None
        self._last_snapshot = None
        self._build()
        self.refresh()

    def _build(self):
        self.grid_columnconfigure(0, weight=3)
        self.grid_columnconfigure(1, weight=2)
        self.grid_rowconfigure(1, weight=1)

        header = ctk.CTkFrame(self, fg_color="transparent")
        header.grid(row=0, column=0, columnspan=2, sticky="ew", pady=(0, 18))
        ctk.CTkLabel(header, text="Control Center", font=FONTS["display"], text_color=COLORS["text_primary"]).pack(anchor="w")
        ctk.CTkLabel(
            header,
            text="Live status for the desktop agent and connected mobile decks.",
            font=FONTS["body"],
            text_color=COLORS["text_secondary"],
        ).pack(anchor="w", pady=(4, 0))

        stats = ctk.CTkFrame(self, fg_color="transparent")
        stats.grid(row=1, column=0, sticky="nsew", padx=(0, 12))
        stats.grid_columnconfigure((0, 1), weight=1)

        self._button_count = self._stat_card(stats, 0, 0, "Buttons", "0")
        self._device_count = self._stat_card(stats, 0, 1, "Connected Phones", "0")
        self._status_value = self._stat_card(stats, 1, 0, "Agent Status", "Waiting")
        self._endpoint_value = self._stat_card(stats, 1, 1, "Connect To", "--")

        activity_card = ctk.CTkFrame(
            stats,
            fg_color=COLORS["bg_elevated"],
            border_width=1,
            border_color=COLORS["border"],
            corner_radius=18,
        )
        activity_card.grid(row=2, column=0, columnspan=2, sticky="nsew", pady=(14, 0))
        activity_card.grid_rowconfigure(1, weight=1)
        activity_card.grid_columnconfigure(0, weight=1)
        ctk.CTkLabel(activity_card, text="Activity Feed", font=FONTS["subheading"], text_color=COLORS["text_primary"]).grid(
            row=0, column=0, sticky="w", padx=18, pady=(16, 8)
        )
        self._activity_box = ctk.CTkTextbox(
            activity_card,
            fg_color=COLORS["bg_hover"],
            border_width=0,
            font=FONTS["mono"],
            text_color=COLORS["text_secondary"],
        )
        self._activity_box.grid(row=1, column=0, sticky="nsew", padx=18, pady=(0, 18))
        self._activity_box.insert("end", f"[{self._time()}] Dashboard initialized.\n")
        self._activity_box.configure(state="disabled")

        side = ctk.CTkFrame(
            self,
            fg_color=COLORS["bg_elevated"],
            border_width=1,
            border_color=COLORS["border"],
            corner_radius=18,
        )
        side.grid(row=1, column=1, sticky="nsew", padx=(12, 0))
        ctk.CTkLabel(side, text="Connection Monitor", font=FONTS["heading"], text_color=COLORS["text_primary"]).pack(
            anchor="w", padx=18, pady=(16, 4)
        )
        ctk.CTkLabel(
            side,
            text="Quick facts to help users pair their phone with this PC.",
            font=FONTS["small"],
            text_color=COLORS["text_muted"],
            wraplength=300,
            justify="left",
        ).pack(anchor="w", padx=18, pady=(0, 14))
        self._info_row(side, "Local IP", self._get_local_ip())
        self._info_row(side, "WebSocket Port", str(self.ws.port))
        self._last_action_value = self._info_row(side, "Last Action", "None yet")
        self._info_row(side, "Button Source", "Desktop database")

    def _stat_card(self, parent, row, column, title, value):
        card = ctk.CTkFrame(
            parent,
            fg_color=COLORS["bg_elevated"],
            border_width=1,
            border_color=COLORS["border"],
            corner_radius=18,
        )
        card.grid(row=row, column=column, sticky="nsew", padx=(0 if column == 0 else 8, 8 if column == 0 else 0), pady=(0, 14))
        ctk.CTkLabel(card, text=title.upper(), font=FONTS["caption"], text_color=COLORS["text_muted"]).pack(
            anchor="w", padx=18, pady=(16, 4)
        )
        value_label = ctk.CTkLabel(card, text=value, font=FONTS["heading"], text_color=COLORS["text_primary"])
        value_label.pack(anchor="w", padx=18, pady=(0, 16))
        return value_label

    def _info_row(self, parent, label, value):
        row = ctk.CTkFrame(parent, fg_color=COLORS["bg_hover"], corner_radius=14)
        row.pack(fill="x", padx=18, pady=6)
        ctk.CTkLabel(row, text=label, font=FONTS["small_medium"], text_color=COLORS["text_secondary"]).pack(
            anchor="w", padx=14, pady=(12, 2)
        )
        value_label = ctk.CTkLabel(row, text=value, font=FONTS["mono"], text_color=COLORS["text_primary"])
        value_label.pack(anchor="w", padx=14, pady=(0, 12))
        return value_label

    def _append_log(self, message: str):
        self._activity_box.configure(state="normal")
        self._activity_box.insert("end", f"[{self._time()}] {message}\n")
        self._activity_box.see("end")
        self._activity_box.configure(state="disabled")

    def refresh(self):
        snapshot = self.ws.get_status_snapshot()
        button_count = self.db.get_total_button_count()
        self._button_count.configure(text=str(button_count))
        self._device_count.configure(text=str(snapshot["client_count"]))
        self._status_value.configure(
            text="Connected" if snapshot["connected"] else "Waiting",
            text_color=COLORS["success"] if snapshot["connected"] else COLORS["warning"],
        )
        self._endpoint_value.configure(text=f"{self._get_local_ip()}:{self.ws.port}")
        self._last_action_value.configure(text=snapshot["last_action"] or "None yet")

        current_snapshot = (
            snapshot["connected"],
            snapshot["client_count"],
            snapshot["last_client_address"],
            snapshot["last_action"],
        )
        if current_snapshot != self._last_snapshot:
            if snapshot["connected"]:
                detail = snapshot["last_client_address"] or "device"
                self._append_log(f"Phone connected from {detail}.")
            elif self._last_snapshot is not None:
                self._append_log("All phones disconnected.")
            if snapshot["last_action"]:
                self._append_log(f"Last action executed: {snapshot['last_action']}.")
            self._last_snapshot = current_snapshot

        self.after(2000, self.refresh)

    @staticmethod
    def _time():
        return datetime.now().strftime("%H:%M:%S")

    @staticmethod
    def _get_local_ip():
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.connect(("8.8.8.8", 80))
            return sock.getsockname()[0]
        except Exception:
            return socket.gethostbyname(socket.gethostname())
