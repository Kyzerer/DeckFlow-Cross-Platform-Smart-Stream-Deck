import tkinter as tk
from tkinter import ttk, filedialog, messagebox
import uuid
import logging
import json
import os
from manager.button_store import ButtonStore
from manager.icon_extractor import extract_icon_from_exe

logger = logging.getLogger(__name__)

# Available icons — name shown in UI : icon_name sent to Flutter
AVAILABLE_ICONS = {
    "Play": "play_arrow_rounded",
    "Pause": "pause_rounded",
    "Next": "skip_next_rounded",
    "Previous": "skip_previous_rounded",
    "Volume Up": "volume_up_rounded",
    "Volume Down": "volume_down_rounded",
    "Mute": "volume_off_rounded",
    "Screenshot": "screenshot_monitor_rounded",
    "Lock": "lock_rounded",
    "Task Manager": "monitor_heart_rounded",
    "Settings": "settings_rounded",
    "Folder": "folder_rounded",
    "Browser": "language_rounded",
    "Music": "music_note_rounded",
    "Headphones": "headphones_rounded",
    "Game": "sports_esports_rounded",
    "Code": "code_rounded",
    "Terminal": "terminal_rounded",
    "Chat": "chat_rounded",
    "Camera": "camera_rounded",
    "Mic": "mic_rounded",
    "Mic Off": "mic_off_rounded",
    "Star": "star_rounded",
    "Bolt": "bolt_rounded",
    "Rocket": "rocket_launch_rounded",
    "App (custom)": "apps_rounded",
}


class ManagerWindow:
    def __init__(self, store: ButtonStore, on_buttons_changed=None, root=None):
        self._store = store
        self._on_buttons_changed = on_buttons_changed
        self._root = root
        self._window_open = False
        self._win = None
        self._tree = None

    def show(self):
        if self._window_open and self._win and self._win.winfo_exists():
            self._win.lift()
            return
        self._window_open = True
        self._win = tk.Toplevel(self._root)
        self._win.title("DeckFlow Agent")
        self._win.geometry("700x500")
        self._win.configure(bg="#0F0C29")
        self._win.protocol("WM_DELETE_WINDOW", self._on_close)
        self._build_ui()
        self._refresh_list()

    def _on_close(self):
        self._window_open = False
        if self._win:
            self._win.destroy()
            self._win = None

    def _build_ui(self):
        header = tk.Frame(self._win, bg="#1A1A2E", pady=12)
        header.pack(fill="x")
        tk.Label(
            header,
            text="DeckFlow Agent",
            font=("Segoe UI", 16, "bold"),
            fg="white",
            bg="#1A1A2E",
        ).pack(side="left", padx=20)
        tk.Button(
            header,
            text="+ Add Button",
            font=("Segoe UI", 10, "bold"),
            bg="#6C5CE7",
            fg="white",
            relief="flat",
            padx=16,
            pady=6,
            cursor="hand2",
            command=self._open_add_dialog,
        ).pack(side="right", padx=20)

        list_frame = tk.Frame(self._win, bg="#0F0C29")
        list_frame.pack(fill="both", expand=True, padx=20, pady=16)

        cols = ("Label", "Action", "Icon", "App/Keys")
        self._tree = ttk.Treeview(
            list_frame, columns=cols, show="headings", selectmode="browse"
        )
        self._tree.heading("Label", text="Label")
        self._tree.column("Label", width=150)
        self._tree.heading("Action", text="Action")
        self._tree.column("Action", width=160)
        self._tree.heading("Icon", text="Icon")
        self._tree.column("Icon", width=120)
        self._tree.heading("App/Keys", text="App/Keys")
        self._tree.column("App/Keys", width=220)

        style = ttk.Style()
        style.theme_use("clam")
        style.configure(
            "Treeview",
            background="#1A1A2E",
            foreground="white",
            fieldbackground="#1A1A2E",
            rowheight=36,
            font=("Segoe UI", 10),
        )
        style.configure(
            "Treeview.Heading",
            background="#24243E",
            foreground="white",
            font=("Segoe UI", 10, "bold"),
        )

        scrollbar = ttk.Scrollbar(
            list_frame, orient="vertical", command=self._tree.yview
        )
        self._tree.configure(yscrollcommand=scrollbar.set)
        self._tree.pack(side="left", fill="both", expand=True)
        scrollbar.pack(side="right", fill="y")
        self._tree.bind("<Double-1>", self._on_double_click)

        footer = tk.Frame(self._win, bg="#1A1A2E", pady=8)
        footer.pack(fill="x", side="bottom")
        tk.Label(
            footer,
            text="Double-click a button to edit or delete it.",
            font=("Segoe UI", 9),
            fg="#636E72",
            bg="#1A1A2E",
        ).pack()

    def _refresh_list(self):
        if not self._tree:
            return
        for row in self._tree.get_children():
            self._tree.delete(row)
        buttons = self._store.get_all()
        for b in buttons:
            payload = (
                json.loads(b["action_payload"])
                if isinstance(b["action_payload"], str)
                else b["action_payload"]
            )
            detail = payload.get("keys", "") or b.get("exe_path", "") or ""
            icon_display = b.get("icon_name", "") or (
                "custom" if b.get("icon_base64") else ""
            )
            self._tree.insert(
                "",
                "end",
                iid=b["id"],
                values=(b["label"], b["action_type"], icon_display, detail),
            )

    def _open_add_dialog(self):
        _ButtonDialog(
            parent=self._win,
            store=self._store,
            on_save=self._on_save,
        )

    def _on_double_click(self, event):
        selected = self._tree.focus()
        if not selected:
            return
        buttons = self._store.get_all()
        button = next((b for b in buttons if b["id"] == selected), None)
        if button:
            _ButtonDialog(
                parent=self._win,
                store=self._store,
                on_save=self._on_save,
                existing=button,
            )

    def _on_save(self):
        self._refresh_list()
        if self._on_buttons_changed:
            self._on_buttons_changed()


class _ButtonDialog:
    ACTION_TYPES = [
        "open_app",
        "media_play_pause",
        "media_next",
        "media_previous",
        "volume_up",
        "volume_down",
        "volume_mute",
        "screenshot",
        "lock_pc",
        "shortcut",
        "open_settings",
    ]

    def __init__(self, parent, store: ButtonStore, on_save, existing: dict = None):
        self._store = store
        self._on_save = on_save
        self._existing = existing
        self._exe_path = existing.get("exe_path") if existing else None
        self._selected_icon_name = (
            existing.get("icon_name") if existing else "apps_rounded"
        )

        self._win = tk.Toplevel(parent)
        self._win.title("Edit Button" if existing else "Add Button")
        self._win.geometry("520x560")
        self._win.configure(bg="#0F0C29")
        self._win.grab_set()
        self._build()

    def _build(self):
        pad = {"padx": 20, "pady": 6}

        # Label
        tk.Label(
            self._win, text="Label", font=("Segoe UI", 10), fg="#b2bec3", bg="#0F0C29"
        ).pack(anchor="w", **pad)
        self._label_var = tk.StringVar(
            value=self._existing["label"] if self._existing else ""
        )
        tk.Entry(
            self._win,
            textvariable=self._label_var,
            font=("Segoe UI", 11),
            bg="#1A1A2E",
            fg="white",
            insertbackground="white",
            relief="flat",
            width=40,
        ).pack(padx=20, pady=2, fill="x")

        # Action type
        tk.Label(
            self._win,
            text="Action Type",
            font=("Segoe UI", 10),
            fg="#b2bec3",
            bg="#0F0C29",
        ).pack(anchor="w", **pad)
        self._action_var = tk.StringVar(
            value=self._existing["action_type"] if self._existing else "open_app"
        )
        ttk.Combobox(
            self._win,
            textvariable=self._action_var,
            values=self.ACTION_TYPES,
            state="readonly",
            font=("Segoe UI", 10),
            width=38,
        ).pack(padx=20, pady=2, fill="x")
        self._action_var.trace("w", self._on_action_change)

        # Icon picker
        tk.Label(
            self._win, text="Icon", font=("Segoe UI", 10), fg="#b2bec3", bg="#0F0C29"
        ).pack(anchor="w", **pad)
        icon_frame = tk.Frame(self._win, bg="#0F0C29")
        icon_frame.pack(fill="x", padx=20, pady=2)

        icon_names = list(AVAILABLE_ICONS.keys())
        # Find current selection display name
        current_display = "App (custom)"
        for display, val in AVAILABLE_ICONS.items():
            if val == self._selected_icon_name:
                current_display = display
                break

        self._icon_display_var = tk.StringVar(value=current_display)
        icon_combo = ttk.Combobox(
            icon_frame,
            textvariable=self._icon_display_var,
            values=icon_names,
            state="readonly",
            font=("Segoe UI", 10),
            width=30,
        )
        icon_combo.pack(side="left", fill="x", expand=True)
        self._icon_display_var.trace("w", self._on_icon_change)

        tk.Label(
            icon_frame,
            text="(will use app icon if browsing .exe)",
            font=("Segoe UI", 8),
            fg="#636E72",
            bg="#0F0C29",
        ).pack(side="left", padx=(8, 0))

        # App path row
        self._path_frame = tk.Frame(self._win, bg="#0F0C29")
        tk.Label(
            self._path_frame,
            text="App (.exe)",
            font=("Segoe UI", 10),
            fg="#b2bec3",
            bg="#0F0C29",
        ).pack(anchor="w")
        path_row = tk.Frame(self._path_frame, bg="#0F0C29")
        path_row.pack(fill="x")
        self._path_var = tk.StringVar(value=self._exe_path or "")
        tk.Entry(
            path_row,
            textvariable=self._path_var,
            font=("Segoe UI", 10),
            bg="#1A1A2E",
            fg="white",
            insertbackground="white",
            relief="flat",
            width=30,
        ).pack(side="left", fill="x", expand=True)
        tk.Button(
            path_row,
            text="Browse",
            font=("Segoe UI", 9),
            bg="#6C5CE7",
            fg="white",
            relief="flat",
            padx=10,
            cursor="hand2",
            command=self._browse_exe,
        ).pack(side="right", padx=(8, 0))

        # Keys row
        self._keys_frame = tk.Frame(self._win, bg="#0F0C29")
        tk.Label(
            self._keys_frame,
            text="Keys (e.g. ctrl+shift+esc)",
            font=("Segoe UI", 10),
            fg="#b2bec3",
            bg="#0F0C29",
        ).pack(anchor="w")
        existing_payload = {}
        if self._existing:
            try:
                existing_payload = json.loads(
                    self._existing.get("action_payload", "{}")
                )
            except Exception:
                pass
        self._keys_var = tk.StringVar(value=existing_payload.get("keys", ""))
        tk.Entry(
            self._keys_frame,
            textvariable=self._keys_var,
            font=("Segoe UI", 10),
            bg="#1A1A2E",
            fg="white",
            insertbackground="white",
            relief="flat",
        ).pack(fill="x")

        self._on_action_change()

        # Buttons row
        btn_frame = tk.Frame(self._win, bg="#0F0C29")
        btn_frame.pack(side="bottom", fill="x", padx=20, pady=16)

        if self._existing:
            tk.Button(
                btn_frame,
                text="Delete",
                font=("Segoe UI", 10, "bold"),
                bg="#FF6B6B",
                fg="white",
                relief="flat",
                padx=16,
                pady=8,
                cursor="hand2",
                command=self._delete,
            ).pack(side="left")

        tk.Button(
            btn_frame,
            text="Cancel",
            font=("Segoe UI", 10),
            bg="#2d3436",
            fg="white",
            relief="flat",
            padx=16,
            pady=8,
            cursor="hand2",
            command=self._win.destroy,
        ).pack(side="right", padx=(8, 0))

        tk.Button(
            btn_frame,
            text="Save",
            font=("Segoe UI", 10, "bold"),
            bg="#6C5CE7",
            fg="white",
            relief="flat",
            padx=16,
            pady=8,
            cursor="hand2",
            command=self._save,
        ).pack(side="right")

    def _on_icon_change(self, *args):
        display = self._icon_display_var.get()
        self._selected_icon_name = AVAILABLE_ICONS.get(display, "apps_rounded")

    def _on_action_change(self, *args):
        action = self._action_var.get()
        self._path_frame.pack_forget()
        self._keys_frame.pack_forget()
        if action == "open_app":
            self._path_frame.pack(fill="x", padx=20, pady=6)
        elif action == "shortcut":
            self._keys_frame.pack(fill="x", padx=20, pady=6)

    def _browse_exe(self):
        path = filedialog.askopenfilename(
            title="Select Application",
            filetypes=[("Executable", "*.exe"), ("All Files", "*.*")],
            initialdir="C:\\Program Files",
        )
        if path:
            self._exe_path = path
            self._path_var.set(path)
            if not self._label_var.get():
                name = os.path.splitext(os.path.basename(path))[0]
                self._label_var.set(name.title())

    def _delete(self):
        if messagebox.askyesno("Delete Button", f'Delete "{self._existing["label"]}"?'):
            self._store.delete(self._existing["id"])
            self._win.destroy()
            self._on_save()

    def _save(self):
        label = self._label_var.get().strip()
        if not label:
            messagebox.showerror("Error", "Please enter a label.")
            return

        action_type = self._action_var.get()
        payload = {}
        exe_path = None
        icon_b64 = None

        if action_type == "open_app":
            exe_path = self._exe_path
            if not exe_path:
                messagebox.showerror("Error", "Please select an .exe file.")
                return
            payload = {"exe_path": exe_path}
            # Extract icon from exe — overrides manual icon selection.
            icon_b64 = extract_icon_from_exe(exe_path)

        elif action_type == "shortcut":
            keys = self._keys_var.get().strip()
            if keys:
                payload = {"keys": keys}

        button = {
            "id": self._existing["id"] if self._existing else str(uuid.uuid4()),
            "label": label,
            "exe_path": exe_path,
            "action_type": action_type,
            "action_payload": payload,
            "icon_base64": icon_b64,
            "icon_name": self._selected_icon_name if not icon_b64 else None,
            "color": "#6C5CE7",
        }

        if self._existing:
            self._store.update(button)
        else:
            self._store.add(button)

        self._win.destroy()
        self._on_save()
