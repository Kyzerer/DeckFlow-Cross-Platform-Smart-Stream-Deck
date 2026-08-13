import customtkinter as ctk

from manager.ui.theme import AppTheme, COLORS, FONTS


class UIToastNotification(ctk.CTkFrame):
    def __init__(self, parent_window, message, notification_type="info", display_duration_ms=3000):
        accent = {
            "success": COLORS["success"],
            "error": COLORS["danger"],
            "warning": COLORS["warning"],
        }.get(notification_type, COLORS["accent"])
        super().__init__(
            parent_window,
            fg_color=COLORS["bg_elevated"],
            border_width=1,
            border_color=accent,
            corner_radius=16,
        )
        self._parent = parent_window
        strip = ctk.CTkFrame(self, width=6, fg_color=accent, corner_radius=16)
        strip.pack(side="left", fill="y", padx=(0, 10))
        ctk.CTkLabel(
            self,
            text=message,
            font=FONTS["small_medium"],
            text_color=COLORS["text_primary"],
            justify="left",
        ).pack(side="left", padx=(6, 16), pady=14)

        self._parent.update_idletasks()
        width = 360
        x = max(16, self._parent.winfo_width() - width - 24)
        y = max(16, self._parent.winfo_height() - 78)
        self.place(x=x, y=y, width=width, height=54)
        self.after(display_duration_ms, self.destroy)
