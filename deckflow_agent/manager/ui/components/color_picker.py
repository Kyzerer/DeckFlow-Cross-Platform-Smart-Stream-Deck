import customtkinter as ctk

from manager.ui.theme import COLORS, FONTS, PRESET_COLORS


class ColorPickerDialog(ctk.CTkToplevel):
    COLS = 7

    def __init__(self, parent, initial: str = "#6C5CE7", on_select=None):
        super().__init__(parent)
        self.title("Choose Color")
        self.resizable(False, False)
        self.transient(parent)
        self.grab_set()
        self.configure(fg_color=COLORS["bg_elevated"])
        self._selected = initial
        self._on_select = on_select
        self._swatches: dict[str, ctk.CTkFrame] = {}
        self._hex_var = ctk.StringVar(value=initial)
        self._preview = None
        self._build()

    def _build(self):
        ctk.CTkLabel(self, text="Button Color", font=FONTS["heading"], text_color=COLORS["text_primary"]).pack(
            anchor="w", padx=24, pady=(20, 4)
        )
        ctk.CTkLabel(
            self,
            text="Pick an accent color for this button.",
            font=FONTS["small"],
            text_color=COLORS["text_muted"],
        ).pack(anchor="w", padx=24, pady=(0, 16))

        grid = ctk.CTkFrame(self, fg_color="transparent")
        grid.pack(padx=20, pady=(0, 16))
        for index, color in enumerate(PRESET_COLORS):
            row, col = divmod(index, self.COLS)
            cell = ctk.CTkFrame(
                grid,
                width=42,
                height=42,
                fg_color=color,
                corner_radius=12,
                border_width=2,
                border_color="white" if color == self._selected else COLORS["border"],
            )
            cell.grid(row=row, column=col, padx=4, pady=4)
            cell.pack_propagate(False)
            cell.bind("<Button-1>", lambda _e, value=color: self._pick(value))
            self._swatches[color] = cell

        row = ctk.CTkFrame(self, fg_color="transparent")
        row.pack(fill="x", padx=24, pady=(0, 16))
        ctk.CTkLabel(row, text="Custom hex", font=FONTS["small"], text_color=COLORS["text_secondary"]).pack(side="left")
        ctk.CTkEntry(
            row,
            textvariable=self._hex_var,
            width=110,
            fg_color=COLORS["bg_hover"],
            border_color=COLORS["border"],
            font=FONTS["mono"],
        ).pack(side="left", padx=(10, 8))
        ctk.CTkButton(
            row,
            text="Apply",
            width=72,
            fg_color=COLORS["accent"],
            hover_color=COLORS["accent_hover"],
            command=self._apply_hex,
        ).pack(side="left")

        self._preview = ctk.CTkFrame(self, height=32, fg_color=self._selected, corner_radius=10)
        self._preview.pack(fill="x", padx=24, pady=(0, 16))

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

    def _pick(self, color: str):
        if self._selected in self._swatches:
            self._swatches[self._selected].configure(border_color=COLORS["border"])
        self._selected = color
        if color in self._swatches:
            self._swatches[color].configure(border_color="white")
        self._hex_var.set(color)
        self._preview.configure(fg_color=color)

    def _apply_hex(self):
        value = self._hex_var.get().strip()
        if not value.startswith("#"):
            value = f"#{value}"
        if len(value) in {4, 7}:
            self._pick(value)

    def _confirm(self):
        if self._on_select:
            self._on_select(self._selected)
        self.destroy()
