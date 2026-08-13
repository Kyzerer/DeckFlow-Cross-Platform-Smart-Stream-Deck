import customtkinter as ctk

from manager.ui.theme import COLORS, FONTS


class Sidebar(ctk.CTkFrame):
    NAV_ITEMS = [
        ("dashboard", "Dashboard", "Overview"),
        ("buttons", "Buttons", "Manager"),
        ("settings", "Settings", "Agent"),
    ]

    def __init__(self, master, on_nav, port: int):
        super().__init__(master, width=232, fg_color=COLORS["sidebar_bg"], corner_radius=0)
        self.pack_propagate(False)
        self._on_nav = on_nav
        self._port = port
        self._nav_buttons: dict[str, ctk.CTkButton] = {}
        self._status_dot = None
        self._status_label = None
        self._client_label = None
        self._active = None
        self._build()

    def _build(self):
        brand = ctk.CTkFrame(self, fg_color="transparent")
        brand.pack(fill="x", padx=18, pady=(22, 18))

        self._avatar_container = ctk.CTkFrame(brand, width=42, height=42, fg_color=COLORS["accent"], corner_radius=14)
        self._avatar_container.pack(side="left")
        self._avatar_container.pack_propagate(False)
        
        self._avatar_label = ctk.CTkLabel(
            self._avatar_container,
            text="D",
            font=("Segoe UI", 20, "bold"),
            text_color="white",
        )
        self._avatar_label.place(relx=0.5, rely=0.5, anchor="center")

        titles = ctk.CTkFrame(brand, fg_color="transparent")
        titles.pack(side="left", padx=(12, 0))
        self._name_label = ctk.CTkLabel(titles, text="DeckFlow", font=FONTS["heading"], text_color=COLORS["text_primary"])
        self._name_label.pack(anchor="w")
        ctk.CTkLabel(
            titles,
            text="Desktop Agent",
            font=FONTS["caption"],
            text_color=COLORS["text_muted"],
        ).pack(anchor="w")

        ctk.CTkLabel(
            self,
            text="Workspace",
            font=FONTS["caption"],
            text_color=COLORS["text_muted"],
        ).pack(anchor="w", padx=18, pady=(0, 8))

        nav = ctk.CTkFrame(self, fg_color="transparent")
        nav.pack(fill="x", padx=10)

        for page_key, title, subtitle in self.NAV_ITEMS:
            btn = ctk.CTkButton(
                nav,
                text=f"{title}\n{subtitle}",
                height=54,
                anchor="w",
                fg_color="transparent",
                hover_color=COLORS["sidebar_hover"],
                text_color=COLORS["text_secondary"],
                font=FONTS["small_medium"],
                corner_radius=12,
                command=lambda key=page_key: self._on_nav(key),
            )
            btn.pack(fill="x", pady=4)
            self._nav_buttons[page_key] = btn

        ctk.CTkFrame(self, fg_color="transparent").pack(fill="both", expand=True)

        status_card = ctk.CTkFrame(
            self,
            fg_color=COLORS["sidebar_active"],
            corner_radius=16,
            border_width=1,
            border_color=COLORS["border"],
        )
        status_card.pack(fill="x", padx=14, pady=(0, 16))

        top = ctk.CTkFrame(status_card, fg_color="transparent")
        top.pack(fill="x", padx=14, pady=(14, 6))
        self._status_dot = ctk.CTkLabel(top, text="●", text_color=COLORS["warning"], font=FONTS["body"])
        self._status_dot.pack(side="left")
        self._status_label = ctk.CTkLabel(
            top,
            text="Waiting for device",
            font=FONTS["small_medium"],
            text_color=COLORS["text_primary"],
        )
        self._status_label.pack(side="left", padx=(8, 0))

        self._client_label = ctk.CTkLabel(
            status_card,
            text=f"WebSocket :{self._port}",
            font=FONTS["caption"],
            text_color=COLORS["text_muted"],
            justify="left",
        )
        self._client_label.pack(anchor="w", padx=14, pady=(0, 14))

    def set_active(self, page: str):
        if self._active and self._active in self._nav_buttons:
            self._nav_buttons[self._active].configure(
                fg_color="transparent",
                text_color=COLORS["text_secondary"],
            )
        self._active = page
        if page in self._nav_buttons:
            self._nav_buttons[page].configure(
                fg_color=COLORS["accent_dim"],
                text_color=COLORS["accent_light"],
            )

    def update_status(self, connected: bool, client_count: int, client_label: str | None = None):
        self._status_dot.configure(text_color=COLORS["success"] if connected else COLORS["warning"])
        self._status_label.configure(
            text=f"{client_count} device connected" if connected else "Waiting for device"
        )
        detail = client_label or f"WebSocket :{self._port}"
        self._client_label.configure(text=detail)

    def update_profile(self, display_name: str | None, photo_base64: str | None):
        # Update name label
        if display_name:
            self._name_label.configure(text=display_name)
        else:
            self._name_label.configure(text="DeckFlow")

        # Update avatar
        if photo_base64:
            try:
                import base64
                import io
                from PIL import Image
                
                # Decode base64
                image_data = base64.b64decode(photo_base64)
                pil_image = Image.open(io.BytesIO(image_data))
                # Resize if needed (ctk handles high DPI with CTkImage)
                ctk_image = ctk.CTkImage(light_image=pil_image, dark_image=pil_image, size=(42, 42))
                
                # Render it in the avatar widget
                for widget in self._avatar_container.winfo_children():
                    widget.destroy()
                
                lbl = ctk.CTkLabel(self._avatar_container, image=ctk_image, text="")
                lbl.place(relx=0.5, rely=0.5, anchor="center")
            except Exception:
                pass
        else:
            # Revert to default "D" text
            for widget in self._avatar_container.winfo_children():
                widget.destroy()
            initial = (display_name or "D")[0].upper()
            ctk.CTkLabel(
                self._avatar_container,
                text=initial,
                font=("Segoe UI", 20, "bold"),
                text_color="white",
            ).place(relx=0.5, rely=0.5, anchor="center")
