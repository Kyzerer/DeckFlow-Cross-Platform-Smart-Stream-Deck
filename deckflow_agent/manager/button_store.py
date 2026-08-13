import json
import logging
import os
import sqlite3

logger = logging.getLogger(__name__)

DB_PATH = os.path.join(os.path.dirname(__file__), "..", "deckflow.db")


class ButtonStore:
    def __init__(self):
        self._setup_db()

    def _get_conn(self):
        return sqlite3.connect(DB_PATH)

    def _setup_db(self):
        with self._get_conn() as conn:
            # 1. Create app_config table for settings like active profile
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS app_config (
                    key TEXT PRIMARY KEY,
                    value TEXT NOT NULL
                )
                """
            )
            # 2. Create buttons table
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS buttons (
                    id TEXT PRIMARY KEY,
                    label TEXT NOT NULL,
                    exe_path TEXT,
                    action_type TEXT NOT NULL,
                    action_payload TEXT NOT NULL DEFAULT '{}',
                    icon_base64 TEXT,
                    icon_name TEXT,
                    color TEXT NOT NULL DEFAULT '#6C5CE7',
                    position INTEGER NOT NULL DEFAULT 0
                )
                """
            )
            # 3. Add profile column to buttons table if it does not exist
            try:
                conn.execute("ALTER TABLE buttons ADD COLUMN profile TEXT NOT NULL DEFAULT 'default'")
            except sqlite3.OperationalError:
                pass  # column already exists
            # 4. Add animation_type column to buttons table if it does not exist
            try:
                conn.execute("ALTER TABLE buttons ADD COLUMN animation_type TEXT NOT NULL DEFAULT 'none'")
            except sqlite3.OperationalError:
                pass  # column already exists
            conn.commit()

            # 4. Insert default buttons for all default profiles if empty
            for profile in ["default", "Streaming", "Gaming", "Video Editing"]:
                count = conn.execute("SELECT COUNT(*) FROM buttons WHERE profile = ?", (profile,)).fetchone()[0]
                if count == 0:
                    self._insert_profile_defaults(conn, profile)

        logger.info("ButtonStore initialized.")

    def _insert_profile_defaults(self, conn, profile):
        if profile == "default":
            defaults = [
                ("media_prev", "Previous", None, "media_previous", "{}", None, "skip_previous_rounded", "#6C5CE7", 0, "default"),
                ("media_play", "Play/Pause", None, "media_play_pause", "{}", None, "play_arrow_rounded", "#00CEC9", 1, "default"),
                ("media_next", "Next", None, "media_next", "{}", None, "skip_next_rounded", "#6C5CE7", 2, "default"),
                ("vol_down", "Vol Down", None, "volume_down", "{}", None, "volume_down_rounded", "#0984E3", 3, "default"),
                ("vol_mute", "Mute", None, "volume_mute", "{}", None, "volume_off_rounded", "#E17055", 4, "default"),
                ("vol_up", "Vol Up", None, "volume_up", "{}", None, "volume_up_rounded", "#0984E3", 5, "default"),
                ("screenshot", "Screenshot", None, "screenshot", "{}", None, "screenshot_monitor_rounded", "#00B894", 6, "default"),
                ("task_manager", "Task Mgr", None, "shortcut", '{"keys":"ctrl+shift+esc"}', None, "monitor_heart_rounded", "#6C5CE7", 7, "default"),
            ]
        elif profile == "Streaming":
            defaults = [
                ("stream_start", "Start Live", None, "shortcut", '{"keys":"ctrl+f1"}', None, "live_tv_rounded", "#FF6B6B", 0, "Streaming"),
                ("stream_stop", "Stop Live", None, "shortcut", '{"keys":"ctrl+f2"}', None, "video_call_rounded", "#E17055", 1, "Streaming"),
                ("mic_mute", "Mic Mute", None, "volume_mute", "{}", None, "mic_off_rounded", "#E84393", 2, "Streaming"),
                ("vol_up_str", "Vol Up", None, "volume_up", "{}", None, "volume_up_rounded", "#0984E3", 3, "Streaming"),
                ("vol_down_str", "Vol Down", None, "volume_down", "{}", None, "volume_down_rounded", "#0984E3", 4, "Streaming"),
            ]
        elif profile == "Gaming":
            defaults = [
                ("game_discord", "Discord", None, "open_app", '{"exe_path":"C:\\\\Windows\\\\System32\\\\notepad.exe"}', None, "chat_rounded", "#6C5CE7", 0, "Gaming"),
                ("game_spotify", "Spotify", None, "media_play_pause", "{}", None, "music_note_rounded", "#00CEC9", 1, "Gaming"),
                ("game_mute", "Mute", None, "volume_mute", "{}", None, "volume_off_rounded", "#E17055", 2, "Gaming"),
                ("game_taskmgr", "Task Mgr", None, "shortcut", '{"keys":"ctrl+shift+esc"}', None, "monitor_heart_rounded", "#0984E3", 3, "Gaming"),
            ]
        elif profile == "Video Editing":
            defaults = [
                ("edit_undo", "Undo", None, "shortcut", '{"keys":"ctrl+z"}', None, "skip_previous_rounded", "#636E72", 0, "Video Editing"),
                ("edit_redo", "Redo", None, "shortcut", '{"keys":"ctrl+y"}', None, "skip_next_rounded", "#636E72", 1, "Video Editing"),
                ("edit_cut", "Cut", None, "shortcut", '{"keys":"ctrl+x"}', None, "bolt_rounded", "#E17055", 2, "Video Editing"),
                ("edit_play", "Play/Pause", None, "shortcut", '{"keys":"space"}', None, "play_arrow_rounded", "#00B894", 3, "Video Editing"),
            ]
        else:
            defaults = []

        if defaults:
            conn.executemany(
                """
                INSERT OR IGNORE INTO buttons
                (id, label, exe_path, action_type, action_payload, icon_base64, icon_name, color, position, profile)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                defaults,
            )
            conn.commit()
            logger.info("Defaults seeded for profile: %s", profile)

    def get_active_profile(self) -> str:
        with self._get_conn() as conn:
            row = conn.execute("SELECT value FROM app_config WHERE key = 'active_profile'").fetchone()
            return row[0] if row else "default"

    def get_all_profiles(self) -> list[str]:
        presets = ["default", "Streaming", "Gaming", "Video Editing"]
        with self._get_conn() as conn:
            rows = conn.execute("SELECT DISTINCT profile FROM buttons").fetchall()
        profiles = set(presets)
        for row in rows:
            if row[0]:
                profiles.add(row[0])
        return sorted(list(profiles))

    def set_active_profile(self, profile: str):
        with self._get_conn() as conn:
            conn.execute(
                "INSERT OR REPLACE INTO app_config (key, value) VALUES ('active_profile', ?)",
                (profile,)
            )
            conn.commit()
        logger.info("Active profile switched to: %s", profile)

    def _normalize_button(self, row) -> dict:
        columns = [
            "id",
            "label",
            "exe_path",
            "action_type",
            "action_payload",
            "icon_base64",
            "icon_name",
            "color",
            "position",
            "profile",
            "animation_type",
        ]
        button = dict(zip(columns, row))
        try:
            button["action_payload"] = json.loads(button["action_payload"] or "{}")
        except json.JSONDecodeError:
            button["action_payload"] = {}
        return button

    def get_all(self, profile=None) -> list[dict]:
        if profile is None:
            profile = self.get_active_profile()
        with self._get_conn() as conn:
            rows = conn.execute(
                "SELECT * FROM buttons WHERE profile = ? ORDER BY position ASC",
                (profile,)
            ).fetchall()
            if not rows:
                self._insert_profile_defaults(conn, profile)
                rows = conn.execute(
                    "SELECT * FROM buttons WHERE profile = ? ORDER BY position ASC",
                    (profile,)
                ).fetchall()
        return [self._normalize_button(row) for row in rows]

    def get_total_button_count(self) -> int:
        with self._get_conn() as conn:
            return conn.execute("SELECT COUNT(*) FROM buttons").fetchone()[0]

    def get_by_id(self, button_id: str) -> dict | None:
        with self._get_conn() as conn:
            row = conn.execute("SELECT * FROM buttons WHERE id = ?", (button_id,)).fetchone()
        return self._normalize_button(row) if row else None

    def add(self, button: dict):
        profile = button.get("profile") or self.get_active_profile()
        with self._get_conn() as conn:
            count = conn.execute("SELECT COUNT(*) FROM buttons WHERE profile = ?", (profile,)).fetchone()[0]
            conn.execute(
                """
                INSERT INTO buttons
                (id, label, exe_path, action_type, action_payload,
                 icon_base64, icon_name, color, position, profile, animation_type)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    button["id"],
                    button["label"],
                    button.get("exe_path"),
                    button["action_type"],
                    json.dumps(button.get("action_payload", {})),
                    button.get("icon_base64"),
                    button.get("icon_name"),
                    button.get("color", "#6C5CE7"),
                    count,
                    profile,
                    button.get("animation_type", "none"),
                ),
            )
            conn.commit()
        logger.info("Button added: %s (Profile: %s)", button["label"], profile)

    def update(self, button: dict):
        with self._get_conn() as conn:
            conn.execute(
                """
                UPDATE buttons SET
                    label = ?,
                    exe_path = ?,
                    action_type = ?,
                    action_payload = ?,
                    icon_base64 = ?,
                    icon_name = ?,
                    color = ?,
                    animation_type = ?
                WHERE id = ?
                """,
                (
                    button["label"],
                    button.get("exe_path"),
                    button["action_type"],
                    json.dumps(button.get("action_payload", {})),
                    button.get("icon_base64"),
                    button.get("icon_name"),
                    button.get("color", "#6C5CE7"),
                    button.get("animation_type", "none"),
                    button["id"],
                ),
            )
            conn.commit()
        logger.info("Button updated: %s", button["label"])

    def delete(self, button_id: str):
        btn = self.get_by_id(button_id)
        profile = btn.get("profile") if btn else "default"
        with self._get_conn() as conn:
            conn.execute("DELETE FROM buttons WHERE id = ?", (button_id,))
            conn.commit()
        self.normalize_positions(profile)
        logger.info("Button deleted: %s", button_id)

    def swap_positions(self, id_a: str, pos_a: int, id_b: str, pos_b: int):
        with self._get_conn() as conn:
            conn.execute("UPDATE buttons SET position = ? WHERE id = ?", (pos_b, id_a))
            conn.execute("UPDATE buttons SET position = ? WHERE id = ?", (pos_a, id_b))
            conn.commit()
        logger.info("Swapped positions: %s <-> %s", id_a, id_b)

    def move(self, button_id: str, direction: int) -> bool:
        btn = self.get_by_id(button_id)
        if not btn:
            return False
        profile = btn.get("profile", "default")
        buttons = self.get_all(profile)
        index = next((i for i, button in enumerate(buttons) if button["id"] == button_id), None)
        if index is None:
            return False

        target_index = index + direction
        if target_index < 0 or target_index >= len(buttons):
            return False

        current = buttons[index]
        target = buttons[target_index]
        self.swap_positions(
            current["id"],
            current["position"],
            target["id"],
            target["position"],
        )
        self.normalize_positions(profile)
        return True

    def normalize_positions(self, profile=None):
        if profile is None:
            profile = self.get_active_profile()
        buttons = self.get_all(profile)
        with self._get_conn() as conn:
            for index, button in enumerate(buttons):
                conn.execute(
                    "UPDATE buttons SET position = ? WHERE id = ?",
                    (index, button["id"]),
                )
            conn.commit()

    def rename_profile(self, old_name: str, new_name: str):
        with self._get_conn() as conn:
            conn.execute(
                "UPDATE buttons SET profile = ? WHERE profile = ?",
                (new_name, old_name)
            )
            conn.commit()
        # If the active profile matches the old name, update it
        if self.get_active_profile() == old_name:
            self.set_active_profile(new_name)

    def delete_profile(self, profile: str):
        with self._get_conn() as conn:
            conn.execute(
                "DELETE FROM buttons WHERE profile = ?",
                (profile,)
            )
            conn.commit()
        # If the active profile was deleted, switch back to 'default'
        if self.get_active_profile() == profile:
            self.set_active_profile("default")

    def to_json_payload(self) -> list[dict]:
        buttons = self.get_all()
        return [
            {
                "id": button["id"],
                "label": button["label"],
                "action_type": button["action_type"],
                "action_payload": button["action_payload"],
                "icon_base64": button["icon_base64"],
                "icon_name": button["icon_name"],
                "color": button["color"],
                "position": button["position"],
                "profile": button.get("profile", "default"),
                "animation_type": button.get("animation_type", "none"),
            }
            for button in buttons
        ]


