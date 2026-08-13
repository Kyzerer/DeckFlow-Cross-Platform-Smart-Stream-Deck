import os
import uuid
from tkinter import filedialog, messagebox

import customtkinter as ctk

from manager.icon_extractor import extract_icon_from_exe
from manager.ui.components.color_picker import ColorPickerDialog
from manager.ui.components.icon_picker import IconPickerDialog
from manager.ui.theme import ACTION_DETAILS, ACTION_OPTIONS, COLORS, FONTS, ICON_EMOJIS


class UIAddButtonDialog(ctk.CTkToplevel):
    def __init__(self, parent, on_save_callback, existing_button=None):
        super().__init__(parent)
        self.title("Edit Button" if existing_button else "Add Button")
        self.geometry("560x640")
        self.resizable(False, False)
        self.transient(parent)
        self.grab_set()
        self.configure(fg_color=COLORS["bg_elevated"])

        self._existing = existing_button
        self._on_save = on_save_callback

        payload = existing_button.get("action_payload", {}) if existing_button else {}
        self._button_id = existing_button["id"] if existing_button else str(uuid.uuid4())
        self._selected_color = (existing_button or {}).get("color", COLORS["accent"])
        self._selected_icon = (existing_button or {}).get("icon_name", "apps_rounded")
        self._icon_base64 = (existing_button or {}).get("icon_base64")

        self._label_var = ctk.StringVar(value=(existing_button or {}).get("label", ""))
        self._action_label_var = ctk.StringVar(
            value=ACTION_OPTIONS.get((existing_button or {}).get("action_type", "open_app"))
        )
        self._path_var = ctk.StringVar(value=(existing_button or {}).get("exe_path", ""))
        self._shortcut_var = ctk.StringVar(value=payload.get("keys", ""))
        self._info_text = None
        self._color_preview = None
        self._icon_preview = None
        self._build()
        self._sync_action_fields()

    def _build(self):
        ctk.CTkLabel(self, text="Button Setup", font=FONTS["heading"], text_color=COLORS["text_primary"]).pack(
            anchor="w", padx=24, pady=(22, 4)
        )
        ctk.CTkLabel(
            self,
            text="Create buttons that sync instantly to connected phones.",
            font=FONTS["small"],
            text_color=COLORS["text_muted"],
        ).pack(anchor="w", padx=24, pady=(0, 18))

        self._field_label("Label")
        ctk.CTkEntry(
            self,
            textvariable=self._label_var,
            placeholder_text="Launch Photoshop",
            height=40,
            fg_color=COLORS["bg_hover"],
            border_color=COLORS["border"],
        ).pack(fill="x", padx=24, pady=(0, 12))

        self._field_label("Action")
        values = list(ACTION_OPTIONS.values())
        ctk.CTkOptionMenu(
            self,
            values=values,
            variable=self._action_label_var,
            height=40,
            fg_color=COLORS["bg_hover"],
            button_color=COLORS["accent"],
            button_hover_color=COLORS["accent_hover"],
            dropdown_fg_color=COLORS["bg_elevated"],
            command=lambda _value: self._sync_action_fields(),
        ).pack(fill="x", padx=24, pady=(0, 8))

        self._info_text = ctk.CTkLabel(
            self,
            text="",
            font=FONTS["caption"],
            text_color=COLORS["text_muted"],
            wraplength=500,
            justify="left",
        )
        self._info_text.pack(anchor="w", padx=24, pady=(0, 14))

        self._path_frame = ctk.CTkFrame(self, fg_color="transparent")
        self._field_label("Executable", parent=self._path_frame)
        path_row = ctk.CTkFrame(self._path_frame, fg_color="transparent")
        path_row.pack(fill="x")
        ctk.CTkEntry(
            path_row,
            textvariable=self._path_var,
            height=40,
            fg_color=COLORS["bg_hover"],
            border_color=COLORS["border"],
        ).pack(side="left", fill="x", expand=True, padx=(0, 8))
        ctk.CTkButton(
            path_row,
            text="Browse",
            width=90,
            fg_color=COLORS["accent"],
            hover_color=COLORS["accent_hover"],
            command=self._browse_exe,
        ).pack(side="right")

        self._shortcut_frame = ctk.CTkFrame(self, fg_color="transparent")
        self._field_label("Shortcut Keys", parent=self._shortcut_frame)
        ctk.CTkEntry(
            self._shortcut_frame,
            textvariable=self._shortcut_var,
            placeholder_text="ctrl+shift+esc",
            height=40,
            fg_color=COLORS["bg_hover"],
            border_color=COLORS["border"],
        ).pack(fill="x")

        style_row = ctk.CTkFrame(self, fg_color="transparent")
        style_row.pack(fill="x", padx=24, pady=(16, 16))
        style_row.grid_columnconfigure((0, 1), weight=1)

        icon_card = ctk.CTkFrame(style_row, fg_color=COLORS["bg_hover"], corner_radius=16, border_width=1, border_color=COLORS["border"])
        icon_card.grid(row=0, column=0, sticky="nsew", padx=(0, 8))
        self._field_label("Icon", parent=icon_card, pady=(12, 8), padx=14)
        self._icon_preview = ctk.CTkLabel(icon_card, text="", font=("Segoe UI Emoji", 24))
        self._icon_preview.pack(pady=(0, 8))
        ctk.CTkButton(
            icon_card,
            text="Choose Icon",
            fg_color=COLORS["accent"],
            hover_color=COLORS["accent_hover"],
            command=self._pick_icon,
        ).pack(padx=14, pady=(0, 14), fill="x")

        color_card = ctk.CTkFrame(style_row, fg_color=COLORS["bg_hover"], corner_radius=16, border_width=1, border_color=COLORS["border"])
        color_card.grid(row=0, column=1, sticky="nsew", padx=(8, 0))
        self._field_label("Color", parent=color_card, pady=(12, 8), padx=14)
        self._color_preview = ctk.CTkFrame(color_card, height=46, fg_color=self._selected_color, corner_radius=14)
        self._color_preview.pack(fill="x", padx=14, pady=(0, 8))
        ctk.CTkButton(
            color_card,
            text="Choose Color",
            fg_color=COLORS["accent"],
            hover_color=COLORS["accent_hover"],
            command=self._pick_color,
        ).pack(padx=14, pady=(0, 14), fill="x")

        footer = ctk.CTkFrame(self, fg_color="transparent")
        footer.pack(fill="x", padx=24, pady=(10, 24))
        ctk.CTkButton(
            footer,
            text="Cancel",
            width=96,
            fg_color=COLORS["bg_hover"],
            hover_color=COLORS["bg_active"],
            text_color=COLORS["text_secondary"],
            command=self.destroy,
        ).pack(side="right", padx=(8, 0))
        ctk.CTkButton(
            footer,
            text="Save Button",
            width=120,
            fg_color=COLORS["success"],
            hover_color="#11A06A",
            command=self._save,
        ).pack(side="right")

        self._refresh_previews()

    def _field_label(self, text, parent=None, pady=(0, 6), padx=24):
        ctk.CTkLabel(
            parent or self,
            text=text,
            font=FONTS["small_medium"],
            text_color=COLORS["text_secondary"],
        ).pack(anchor="w", padx=padx, pady=pady)

    def _get_action_key(self) -> str:
        reverse = {label: key for key, label in ACTION_OPTIONS.items()}
        return reverse[self._action_label_var.get()]

    def _sync_action_fields(self):
        action_key = self._get_action_key()
        self._path_frame.pack_forget()
        self._shortcut_frame.pack_forget()
        if action_key == "open_app":
            self._path_frame.pack(fill="x", padx=24, pady=(0, 14))
        elif action_key == "shortcut":
            self._shortcut_frame.pack(fill="x", padx=24, pady=(0, 14))
        self._info_text.configure(text=ACTION_DETAILS.get(action_key, ""))

    def _pick_icon(self):
        IconPickerDialog(self, initial=self._selected_icon, on_select=self._set_icon)

    def _set_icon(self, icon_name: str):
        self._selected_icon = icon_name
        self._icon_base64 = self._existing.get("icon_base64") if self._existing and self._path_var.get() == self._existing.get("exe_path") else None
        self._refresh_previews()

    def _pick_color(self):
        ColorPickerDialog(self, initial=self._selected_color, on_select=self._set_color)

    def _set_color(self, color: str):
        self._selected_color = color
        self._refresh_previews()

    def _refresh_previews(self):
        self._icon_preview.configure(text=ICON_EMOJIS.get(self._selected_icon, "▦"))
        self._color_preview.configure(fg_color=self._selected_color)

    def _browse_exe(self):
        path = filedialog.askopenfilename(
            title="Select Application",
            filetypes=[("Executable", "*.exe"), ("All Files", "*.*")],
            initialdir="C:\\Program Files",
        )
        if path:
            self._path_var.set(path)
            if not self._label_var.get().strip():
                self._label_var.set(os.path.splitext(os.path.basename(path))[0].title())

    def _save(self):
        label = self._label_var.get().strip()
        if not label:
            messagebox.showerror("Missing label", "Please enter a button label.")
            return

        action_type = self._get_action_key()
        payload = {}
        exe_path = None
        icon_base64 = self._icon_base64 if self._existing else None

        if action_type == "open_app":
            exe_path = self._path_var.get().strip()
            if not exe_path:
                messagebox.showerror("Missing executable", "Choose the .exe file this button should launch.")
                return
            payload = {"exe_path": exe_path}
            icon_base64 = extract_icon_from_exe(exe_path)
        elif action_type == "shortcut":
            keys = self._shortcut_var.get().strip()
            if not keys:
                messagebox.showerror("Missing shortcut", "Enter the shortcut keys to send.")
                return
            payload = {"keys": keys}

        self._on_save(
            {
                "id": self._button_id,
                "label": label,
                "exe_path": exe_path,
                "action_type": action_type,
                "action_payload": payload,
                "icon_base64": icon_base64,
                "icon_name": None if icon_base64 else self._selected_icon,
                "color": self._selected_color,
            }
        )
        self.destroy()
