import asyncio
import uuid
from tkinter import messagebox

import customtkinter as ctk

from manager.ui.components.add_button_dialog import UIAddButtonDialog
from manager.ui.components.button_card import UIButtonCard
from manager.ui.theme import ACTION_OPTIONS, COLORS, FONTS, ICON_EMOJIS


class ButtonsPage(ctk.CTkFrame):
    def __init__(self, parent, async_loop, db_store, ws_server, toast_callback=None):
        super().__init__(parent, fg_color="transparent")
        self.loop = async_loop
        self.db = db_store
        self.ws = ws_server
        self.toast = toast_callback
        self.selected_button = None
        self._card_map: dict[str, UIButtonCard] = {}
        self._search_var = ctk.StringVar()
        self._search_var.trace_add("write", lambda *_: self.refresh())
        self._count_label = None
        self._summary_label = None
        self._grid_frame = None
        self._empty_state = None
        self._detail_title = None
        self._detail_meta = None
        self._detail_icon = None
        self._detail_color = None
        self._detail_payload = None
        self._detail_preview = None
        self._move_up_btn = None
        self._move_down_btn = None
        self._edit_btn = None
        self._dup_btn = None
        self._del_btn = None
        self._build()
        self.refresh()

    def _build(self):
        self.grid_columnconfigure(0, weight=3)
        self.grid_columnconfigure(1, weight=2)
        self.grid_rowconfigure(2, weight=1)

        header = ctk.CTkFrame(self, fg_color="transparent")
        header.grid(row=0, column=0, columnspan=2, sticky="ew", pady=(0, 14))
        header.grid_columnconfigure(0, weight=1)

        title_wrap = ctk.CTkFrame(header, fg_color="transparent")
        title_wrap.grid(row=0, column=0, sticky="w")
        ctk.CTkLabel(
            title_wrap,
            text="Button Manager",
            font=FONTS["display"],
            text_color=COLORS["text_primary"],
        ).pack(anchor="w")
        self._count_label = ctk.CTkLabel(
            title_wrap,
            text="0 buttons",
            font=FONTS["body"],
            text_color=COLORS["text_secondary"],
        )
        self._count_label.pack(anchor="w", pady=(4, 0))

        controls = ctk.CTkFrame(header, fg_color="transparent")
        controls.grid(row=0, column=1, sticky="e")
        ctk.CTkEntry(
            controls,
            textvariable=self._search_var,
            width=240,
            height=42,
            placeholder_text="Search buttons or actions",
            fg_color=COLORS["bg_hover"],
            border_color=COLORS["border"],
        ).pack(side="left", padx=(0, 10))
        ctk.CTkButton(
            controls,
            text="+ New Button",
            height=42,
            fg_color=COLORS["accent"],
            hover_color=COLORS["accent_hover"],
            text_color="#061014",
            command=self._create_button,
        ).pack(side="left")

        strip = ctk.CTkFrame(
            self,
            fg_color=COLORS["bg_elevated"],
            border_width=1,
            border_color=COLORS["border"],
            corner_radius=18,
        )
        strip.grid(row=1, column=0, columnspan=2, sticky="ew", pady=(0, 16))
        self._summary_label = ctk.CTkLabel(
            strip,
            text="Desktop config syncs instantly to connected phones.",
            font=FONTS["small"],
            text_color=COLORS["text_secondary"],
        )
        self._summary_label.pack(anchor="w", padx=16, pady=14)

        left = ctk.CTkFrame(
            self,
            fg_color=COLORS["bg_elevated"],
            border_width=1,
            border_color=COLORS["border"],
            corner_radius=24,
        )
        left.grid(row=2, column=0, sticky="nsew", padx=(0, 12))
        left.grid_rowconfigure(1, weight=1)
        left.grid_columnconfigure(0, weight=1)

        left_header = ctk.CTkFrame(left, fg_color="transparent")
        left_header.grid(row=0, column=0, sticky="ew", padx=18, pady=(16, 10))
        ctk.CTkLabel(
            left_header,
            text="Phone Preview",
            font=FONTS["heading"],
            text_color=COLORS["text_primary"],
        ).pack(anchor="w")
        ctk.CTkLabel(
            left_header,
            text="This is the live visual layout your mobile app will render.",
            font=FONTS["small"],
            text_color=COLORS["text_muted"],
        ).pack(anchor="w", pady=(4, 0))

        phone_shell = ctk.CTkFrame(
            left,
            fg_color=COLORS["preview_bg"],
            corner_radius=34,
            border_width=1,
            border_color=COLORS["border"],
        )
        phone_shell.grid(row=1, column=0, sticky="nsew", padx=18, pady=(0, 18))
        phone_shell.grid_rowconfigure(0, weight=1)
        phone_shell.grid_columnconfigure(0, weight=1)
        self._grid_frame = ctk.CTkScrollableFrame(phone_shell, fg_color="transparent")
        self._grid_frame.grid(row=0, column=0, sticky="nsew", padx=18, pady=18)
        for column in range(4):
            self._grid_frame.grid_columnconfigure(column, weight=1, uniform="buttons")

        self._empty_state = ctk.CTkLabel(
            self._grid_frame,
            text="No buttons yet.\nCreate a new action to populate the deck preview.",
            font=FONTS["body"],
            text_color=COLORS["text_muted"],
            justify="center",
        )

        right = ctk.CTkFrame(
            self,
            fg_color=COLORS["bg_elevated"],
            border_width=1,
            border_color=COLORS["border"],
            corner_radius=24,
        )
        right.grid(row=2, column=1, sticky="nsew", padx=(12, 0))

        self._detail_title = ctk.CTkLabel(
            right,
            text="Select a button",
            font=FONTS["heading"],
            text_color=COLORS["text_primary"],
        )
        self._detail_title.pack(anchor="w", padx=18, pady=(18, 4))
        self._detail_meta = ctk.CTkLabel(
            right,
            text="Click a tile to inspect the action, icon, and payload details.",
            font=FONTS["small"],
            text_color=COLORS["text_muted"],
            wraplength=320,
            justify="left",
        )
        self._detail_meta.pack(anchor="w", padx=18, pady=(0, 16))

        preview = ctk.CTkFrame(
            right,
            fg_color=COLORS["bg_hover"],
            corner_radius=20,
            border_width=1,
            border_color=COLORS["border"],
        )
        preview.pack(fill="x", padx=18, pady=(0, 16))
        self._detail_icon = ctk.CTkLabel(
            preview,
            text="▦",
            font=("Segoe UI Emoji", 30),
            text_color=COLORS["text_primary"],
        )
        self._detail_icon.pack(pady=(18, 6))
        self._detail_preview = ctk.CTkLabel(
            preview,
            text="Untitled",
            font=FONTS["small_medium"],
            text_color=COLORS["text_primary"],
        )
        self._detail_preview.pack()
        self._detail_color = ctk.CTkFrame(
            preview,
            height=10,
            fg_color=COLORS["accent"],
            corner_radius=99,
        )
        self._detail_color.pack(fill="x", padx=18, pady=(12, 18))

        self._detail_payload = ctk.CTkTextbox(
            right,
            height=180,
            fg_color=COLORS["bg_hover"],
            border_width=0,
            font=FONTS["mono"],
            text_color=COLORS["text_secondary"],
        )
        self._detail_payload.pack(fill="both", expand=True, padx=18, pady=(0, 16))
        self._detail_payload.insert("end", "Action payload will appear here.")
        self._detail_payload.configure(state="disabled")

        action_row = ctk.CTkFrame(right, fg_color="transparent")
        action_row.pack(fill="x", padx=18, pady=(0, 10))
        self._move_up_btn = self._action_button(action_row, "Move Up", self._move_up)
        self._move_down_btn = self._action_button(action_row, "Move Down", self._move_down)
        self._edit_btn = self._action_button(action_row, "Edit", self._edit_selected)

        action_row_2 = ctk.CTkFrame(right, fg_color="transparent")
        action_row_2.pack(fill="x", padx=18, pady=(0, 18))
        self._dup_btn = self._action_button(action_row_2, "Duplicate", self._duplicate_selected)
        self._del_btn = self._action_button(
            action_row_2,
            "Delete",
            self._delete_selected,
            fg=COLORS["danger"],
            hover="#E05C5C",
        )

        self._set_detail_enabled(False)

    def _action_button(self, parent, text, command, fg=None, hover=None):
        btn = ctk.CTkButton(
            parent,
            text=text,
            height=38,
            fg_color=fg or COLORS["bg_hover"],
            hover_color=hover or COLORS["bg_active"],
            text_color="#081014" if fg == COLORS["accent"] else ("white" if fg else COLORS["text_secondary"]),
            corner_radius=12,
            command=command,
        )
        btn.pack(side="left", fill="x", expand=True, padx=4)
        return btn

    def refresh(self):
        query = self._search_var.get().strip().lower()
        buttons = self.db.get_all()
        filtered = [
            button
            for button in buttons
            if not query
            or query in button["label"].lower()
            or query in button["action_type"].lower()
        ]

        connected = self.ws.get_connected_client_count()
        self._count_label.configure(text=f"{len(buttons)} buttons")
        self._summary_label.configure(
            text=f"{connected} phone connected  |  Desktop remains the source of truth for this layout."
        )

        for child in self._grid_frame.winfo_children():
            child.destroy()
        self._card_map.clear()

        if not filtered:
            self._empty_state.grid(row=0, column=0, columnspan=4, padx=20, pady=40)
        else:
            for index, button in enumerate(filtered):
                row, col = divmod(index, 4)
                card = UIButtonCard(
                    self._grid_frame,
                    button,
                    on_click_callback=self._select_button,
                )
                card.grid(row=row, column=col, sticky="nsew", padx=8, pady=8)
                self._card_map[button["id"]] = card
                if self.selected_button and self.selected_button["id"] == button["id"]:
                    card.set_selected(True)

        if self.selected_button:
            fresh = self.db.get_by_id(self.selected_button["id"])
            if fresh:
                self.selected_button = fresh
                self._render_detail()
            else:
                self.selected_button = None
                self._reset_detail()

    def _select_button(self, button):
        self.selected_button = button
        for button_id, card in self._card_map.items():
            card.set_selected(button_id == button["id"])
        self._render_detail()

    def _render_detail(self):
        button = self.selected_button
        self._detail_title.configure(text=button["label"])
        self._detail_meta.configure(
            text=f"{ACTION_OPTIONS.get(button['action_type'], button['action_type'])}  |  Position {button['position'] + 1}"
        )
        self._detail_icon.configure(text=ICON_EMOJIS.get(button.get("icon_name") or "apps_rounded", "▦"))
        self._detail_preview.configure(text=button["label"])
        self._detail_color.configure(fg_color=button.get("color", COLORS["accent"]))
        payload_text = f"action_type = {button['action_type']}\n\npayload = {button['action_payload']}"
        if button.get("exe_path"):
            payload_text += f"\n\nexe_path = {button['exe_path']}"
        self._detail_payload.configure(state="normal")
        self._detail_payload.delete("1.0", "end")
        self._detail_payload.insert("end", payload_text)
        self._detail_payload.configure(state="disabled")
        self._set_detail_enabled(True)

    def _reset_detail(self):
        self._detail_title.configure(text="Select a button")
        self._detail_meta.configure(text="Click a tile to inspect the action, icon, and payload details.")
        self._detail_icon.configure(text="▦")
        self._detail_preview.configure(text="Untitled")
        self._detail_color.configure(fg_color=COLORS["accent"])
        self._detail_payload.configure(state="normal")
        self._detail_payload.delete("1.0", "end")
        self._detail_payload.insert("end", "Action payload will appear here.")
        self._detail_payload.configure(state="disabled")
        self._set_detail_enabled(False)

    def _set_detail_enabled(self, enabled: bool):
        state = "normal" if enabled else "disabled"
        for button in [
            self._move_up_btn,
            self._move_down_btn,
            self._edit_btn,
            self._dup_btn,
            self._del_btn,
        ]:
            button.configure(state=state)

    def _create_button(self):
        UIAddButtonDialog(self.winfo_toplevel(), on_save_callback=self._save_button)

    def _edit_selected(self):
        if self.selected_button:
            UIAddButtonDialog(
                self.winfo_toplevel(),
                on_save_callback=self._save_button,
                existing_button=self.selected_button,
            )

    def _save_button(self, button_payload):
        existing = self.db.get_by_id(button_payload["id"])
        if existing:
            self.db.update(button_payload)
            self._toast(f"Updated '{button_payload['label']}'.", "success")
        else:
            self.db.add(button_payload)
            self._toast(f"Added '{button_payload['label']}'.", "success")
        self.selected_button = self.db.get_by_id(button_payload["id"])
        self._push_config()
        self.refresh()

    def _move_up(self):
        self._move_selected(-1)

    def _move_down(self):
        self._move_selected(1)

    def _move_selected(self, direction: int):
        if not self.selected_button:
            return
        moved = self.db.move(self.selected_button["id"], direction)
        if moved:
            self.selected_button = self.db.get_by_id(self.selected_button["id"])
            self._push_config()
            self.refresh()

    def _duplicate_selected(self):
        if not self.selected_button:
            return
        duplicate = dict(self.selected_button)
        duplicate["id"] = str(uuid.uuid4())
        duplicate["label"] = f"{self.selected_button['label']} Copy"
        self.db.add(duplicate)
        self.selected_button = self.db.get_by_id(duplicate["id"])
        self._toast(f"Duplicated '{self.selected_button['label']}'.", "success")
        self._push_config()
        self.refresh()

    def _delete_selected(self):
        if not self.selected_button:
            return
        if not messagebox.askyesno("Delete button", f"Delete '{self.selected_button['label']}'?"):
            return
        label = self.selected_button["label"]
        self.db.delete(self.selected_button["id"])
        self.selected_button = None
        self._toast(f"Deleted '{label}'.", "warning")
        self._push_config()
        self.refresh()
        self._reset_detail()

    def _push_config(self):
        try:
            asyncio.run_coroutine_threadsafe(self.ws.push_config_to_all(), self.loop)
        except Exception:
            pass

    def _toast(self, message: str, state: str):
        if self.toast:
            self.toast(message, state)
