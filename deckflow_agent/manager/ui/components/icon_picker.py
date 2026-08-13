import customtkinter as ctk

from manager.ui.theme import COLORS, FONTS, ICON_EMOJIS, ICON_OPTIONS


class IconPickerDialog(ctk.CTkToplevel):
    COLS = 4

    def __init__(self, parent, initial: str = "apps_rounded", on_select=None):
        super().__init__(parent)
        self.title("Choose Icon")
        self.geometry("480x520")
        self.resizable(False, False)
        self.transient(parent)
        self.grab_set()
        self.configure(fg_color=COLORS["bg_elevated"])
        self._selected = initial
        self._on_select = on_select
        self._search_var = ctk.StringVar()
        self._build()
        self._render_grid(ICON_OPTIONS)

    def _build(self):
        ctk.CTkLabel(self, text="Choose Icon", font=FONTS["heading"], text_color=COLORS["text_primary"]).pack(
            anchor="w", padx=24, pady=(20, 4)
        )
        ctk.CTkLabel(
            self,
            text="Select the icon shown on the mobile deck.",
            font=FONTS["small"],
            text_color=COLORS["text_muted"],
        ).pack(anchor="w", padx=24, pady=(0, 12))
        self._search_var.trace_add("write", lambda *_: self._filter())
        ctk.CTkEntry(
            self,
            textvariable=self._search_var,
            placeholder_text="Search icons",
            height=36,
            fg_color=COLORS["bg_hover"],
            border_color=COLORS["border"],
        ).pack(fill="x", padx=24, pady=(0, 12))
        self._scroll = ctk.CTkScrollableFrame(self, fg_color="transparent")
        self._scroll.pack(fill="both", expand=True, padx=16, pady=(0, 12))

        footer = ctk.CTkFrame(self, fg_color="transparent")
        footer.pack(fill="x", padx=24, pady=(0, 20))
        ctk.CTkButton(
            footer,
            text="Cancel",
            width=90,
            fg_color=COLORS["bg_hover"],
            hover_color=COLORS["bg_active"],
            text_color=COLORS["text_secondary"],
            command=self.destroy,
        ).pack(side="right", padx=(8, 0))
        ctk.CTkButton(
            footer,
            text="Select",
            width=90,
            fg_color=COLORS["accent"],
            hover_color=COLORS["accent_hover"],
            command=self._confirm,
        ).pack(side="right")

    def _filter(self):
        query = self._search_var.get().strip().lower()
        if not query:
            self._render_grid(ICON_OPTIONS)
            return
        filtered = {name: icon for name, icon in ICON_OPTIONS.items() if query in name.lower()}
        self._render_grid(filtered)

    def _render_grid(self, options: dict[str, str]):
        for child in self._scroll.winfo_children():
            child.destroy()
        for index, (label, icon_name) in enumerate(options.items()):
            row, col = divmod(index, self.COLS)
            selected = icon_name == self._selected
            cell = ctk.CTkFrame(
                self._scroll,
                fg_color=COLORS["accent_dim"] if selected else COLORS["bg_hover"],
                border_width=1,
                border_color=COLORS["accent"] if selected else COLORS["border"],
                corner_radius=14,
            )
            cell.grid(row=row, column=col, padx=6, pady=6, sticky="nsew")
            self._scroll.grid_columnconfigure(col, weight=1)
            ctk.CTkLabel(
                cell,
                text=ICON_EMOJIS.get(icon_name, "▦"),
                font=("Segoe UI Emoji", 20),
                text_color=COLORS["text_primary"],
            ).pack(pady=(14, 6))
            ctk.CTkLabel(
                cell,
                text=label,
                font=FONTS["caption"],
                text_color=COLORS["text_secondary"],
                wraplength=84,
            ).pack(padx=10, pady=(0, 12))
            cell.bind("<Button-1>", lambda _e, value=icon_name: self._pick(value))
            for child in cell.winfo_children():
                child.bind("<Button-1>", lambda _e, value=icon_name: self._pick(value))

    def _pick(self, icon_name: str):
        self._selected = icon_name
        self._filter()

    def _confirm(self):
        if self._on_select:
            self._on_select(self._selected)
        self.destroy()
