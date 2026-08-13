import socket
import sys

import customtkinter as ctk

from config import AGENT_VERSION, HOST, PORT
from manager.ui.theme import COLORS, FONTS


class SettingsPage(ctk.CTkScrollableFrame):
    def __init__(self, parent):
        super().__init__(parent, fg_color="transparent")
        self._build()

    def _build(self):
        ctk.CTkLabel(self, text="Settings", font=FONTS["display"], text_color=COLORS["text_primary"]).pack(
            anchor="w", padx=8, pady=(8, 4)
        )
        ctk.CTkLabel(
            self,
            text="Connection details and operational notes for the desktop agent.",
            font=FONTS["body"],
            text_color=COLORS["text_secondary"],
        ).pack(anchor="w", padx=8, pady=(0, 18))

        self._section(
            "Connection",
            [
                ("Listen Address", HOST),
                ("WebSocket Port", str(PORT)),
                ("Local IP", self._get_local_ip()),
                ("Emulator Tip", "Use 10.0.2.2 from the Android emulator"),
            ],
        )
        self._section(
            "Runtime",
            [
                ("Agent Version", AGENT_VERSION),
                ("Python", f"{sys.version_info.major}.{sys.version_info.minor}.{sys.version_info.micro}"),
                ("Storage", "Desktop SQLite is the source of truth"),
                ("UI Stack", "CustomTkinter"),
            ],
        )
        self._section(
            "Milestone Notes",
            [
                ("Phone Sync", "Button edits push over the existing WebSocket protocol"),
                ("Reordering", "Buttons can be moved from the manager panel"),
                ("Known Limitation", "Lock PC may still fail on some Windows 11 systems"),
                ("Next Step", "UDP auto-discovery and QR pairing"),
            ],
        )

    def _section(self, title: str, rows: list[tuple[str, str]]):
        ctk.CTkLabel(self, text=title, font=FONTS["subheading"], text_color=COLORS["text_primary"]).pack(
            anchor="w", padx=8, pady=(0, 10)
        )
        card = ctk.CTkFrame(
            self,
            fg_color=COLORS["bg_elevated"],
            border_width=1,
            border_color=COLORS["border"],
            corner_radius=18,
        )
        card.pack(fill="x", padx=8, pady=(0, 22))
        for label, value in rows:
            row = ctk.CTkFrame(card, fg_color="transparent")
            row.pack(fill="x", padx=18, pady=10)
            ctk.CTkLabel(row, text=label, font=FONTS["small_medium"], text_color=COLORS["text_secondary"]).pack(
                side="left"
            )
            ctk.CTkLabel(row, text=value, font=FONTS["mono"], text_color=COLORS["text_primary"]).pack(
                side="right"
            )

    @staticmethod
    def _get_local_ip():
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.connect(("8.8.8.8", 80))
            return sock.getsockname()[0]
        except Exception:
            return socket.gethostbyname(socket.gethostname())
