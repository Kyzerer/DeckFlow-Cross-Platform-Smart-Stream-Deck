import base64
from io import BytesIO

import customtkinter as ctk
from PIL import Image

from manager.ui.theme import AppTheme, COLORS, FONTS, ICON_EMOJIS


class UIButtonCard(ctk.CTkFrame):
    def __init__(self, parent, button_data, on_click_callback=None):
        super().__init__(
            parent,
            fg_color=COLORS["bg_elevated"],
            corner_radius=16,
            border_width=1,
            border_color=COLORS["border"],
        )
        self.data = button_data
        self._on_click = on_click_callback
        self._image_ref = None
        self._is_selected = False
        self.configure(cursor="hand2")
        self._build()

    def _build(self):
        accent = self.data.get("color") or AppTheme.ACCENT
        top_bar = ctk.CTkFrame(self, height=6, fg_color=accent, corner_radius=16)
        top_bar.pack(fill="x", padx=10, pady=(10, 0))
        top_bar.bind("<Button-1>", self._handle_click)

        icon_wrap = ctk.CTkFrame(self, fg_color="transparent")
        icon_wrap.pack(fill="both", expand=True, pady=(12, 8))

        self.icon_label = ctk.CTkLabel(icon_wrap, text="", text_color=COLORS["text_primary"])
        self.icon_label.pack(expand=True)
        self.icon_label.bind("<Button-1>", self._handle_click)
        self._load_icon()

        label = self.data.get("label", "Untitled")
        self.title_label = ctk.CTkLabel(
            self,
            text=label,
            font=FONTS["small_medium"],
            text_color=COLORS["text_primary"],
            wraplength=92,
            justify="center",
        )
        self.title_label.pack(fill="x", padx=10, pady=(0, 6))
        self.title_label.bind("<Button-1>", self._handle_click)

        self.action_label = ctk.CTkLabel(
            self,
            text=self.data.get("action_type", "action"),
            font=FONTS["caption"],
            text_color=COLORS["text_muted"],
        )
        self.action_label.pack(pady=(0, 10))
        self.action_label.bind("<Button-1>", self._handle_click)

        self.bind("<Button-1>", self._handle_click)

    def _load_icon(self):
        try:
            if self.data.get("icon_base64"):
                img_data = base64.b64decode(self.data["icon_base64"])
                image = Image.open(BytesIO(img_data)).resize((34, 34), Image.Resampling.LANCZOS)
                self._image_ref = ctk.CTkImage(light_image=image, dark_image=image, size=(34, 34))
                self.icon_label.configure(image=self._image_ref, text="")
                return
        except Exception:
            pass

        icon_key = self.data.get("icon_name") or "apps_rounded"
        self.icon_label.configure(
            text=ICON_EMOJIS.get(icon_key, "▦"),
            font=AppTheme.get_font(22, family="Segoe UI Emoji"),
        )

    def set_selected(self, selected: bool):
        self._is_selected = selected
        self.configure(
            border_color=COLORS["accent"] if selected else COLORS["border"],
            fg_color=COLORS["bg_active"] if selected else COLORS["bg_elevated"],
        )

    def _handle_click(self, _event=None):
        if self._on_click:
            self._on_click(self.data)
