import customtkinter as ctk


class AppTheme:
    BACKGROUND = "#040404"
    SIDEBAR_BG = "#0A0B0D"
    SURFACE = "#101215"
    SURFACE_ALT = "#171A1F"
    BORDER = "#2A2E35"
    HOVER = "#1D2229"
    ACCENT = "#8BE9FD"
    ACCENT_HOVER = "#6FD7EE"
    ACCENT_SOFT = "#13242B"
    SUCCESS = "#34D399"
    WARNING = "#FBBF24"
    DANGER = "#F87171"
    TEXT = "#F5F7FA"
    TEXT_MUTED = "#B7C0CC"
    TEXT_SOFT = "#78818C"
    PREVIEW_BG = "#090B0E"

    FONT_FAMILY = "Segoe UI"
    MONO_FAMILY = "Consolas"

    @classmethod
    def apply_global_theme(cls):
        ctk.set_appearance_mode("Dark")
        ctk.set_default_color_theme("blue")

    @classmethod
    def get_font(cls, size: int, weight: str = "normal", family: str | None = None):
        tk_weight = "bold" if weight in {"bold", "semibold"} else "normal"
        return (family or cls.FONT_FAMILY, size, tk_weight)


COLORS = {
    "bg": AppTheme.BACKGROUND,
    "sidebar_bg": AppTheme.SIDEBAR_BG,
    "bg_elevated": AppTheme.SURFACE,
    "bg_hover": AppTheme.SURFACE_ALT,
    "bg_active": AppTheme.HOVER,
    "sidebar_hover": AppTheme.HOVER,
    "sidebar_active": AppTheme.ACCENT_SOFT,
    "border": AppTheme.BORDER,
    "accent": AppTheme.ACCENT,
    "accent_hover": AppTheme.ACCENT_HOVER,
    "accent_dim": AppTheme.ACCENT_SOFT,
    "accent_light": "#C8F8FF",
    "success": AppTheme.SUCCESS,
    "warning": AppTheme.WARNING,
    "danger": AppTheme.DANGER,
    "text_primary": AppTheme.TEXT,
    "text_secondary": AppTheme.TEXT_MUTED,
    "text_muted": AppTheme.TEXT_SOFT,
    "preview_bg": AppTheme.PREVIEW_BG,
}

FONTS = {
    "display": AppTheme.get_font(28, "bold"),
    "heading": AppTheme.get_font(20, "bold"),
    "subheading": AppTheme.get_font(15, "bold"),
    "body": AppTheme.get_font(13),
    "small": AppTheme.get_font(12),
    "small_medium": AppTheme.get_font(12, "semibold"),
    "caption": AppTheme.get_font(11),
    "mono": AppTheme.get_font(11, family=AppTheme.MONO_FAMILY),
}

ICON_OPTIONS = {
    "Play": "play_arrow_rounded",
    "Pause": "pause_rounded",
    "Next": "skip_next_rounded",
    "Previous": "skip_previous_rounded",
    "Volume Up": "volume_up_rounded",
    "Volume Down": "volume_down_rounded",
    "Mute": "volume_off_rounded",
    "Screenshot": "screenshot_monitor_rounded",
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
    "Apps": "apps_rounded",
}

ICON_EMOJIS = {
    "play_arrow_rounded": "▶",
    "pause_rounded": "⏸",
    "skip_next_rounded": "⏭",
    "skip_previous_rounded": "⏮",
    "volume_up_rounded": "🔊",
    "volume_down_rounded": "🔉",
    "volume_off_rounded": "🔇",
    "screenshot_monitor_rounded": "📸",
    "monitor_heart_rounded": "🖥",
    "settings_rounded": "⚙",
    "folder_rounded": "📁",
    "language_rounded": "🌐",
    "music_note_rounded": "🎵",
    "headphones_rounded": "🎧",
    "sports_esports_rounded": "🎮",
    "code_rounded": "</>",
    "terminal_rounded": ">_",
    "chat_rounded": "💬",
    "camera_rounded": "📷",
    "mic_rounded": "🎙",
    "mic_off_rounded": "🔕",
    "star_rounded": "★",
    "bolt_rounded": "⚡",
    "rocket_launch_rounded": "🚀",
    "apps_rounded": "▦",
}

PRESET_COLORS = [
    "#8BE9FD",
    "#5EEAD4",
    "#6C5CE7",
    "#0984E3",
    "#00B894",
    "#FBBF24",
    "#E17055",
    "#FF6B6B",
    "#E84393",
    "#2D3436",
    "#34495E",
    "#7F8C8D",
]

ACTION_OPTIONS = {
    "open_app": "Open App",
    "shortcut": "Keyboard Shortcut",
    "media_play_pause": "Play / Pause",
    "media_next": "Next Track",
    "media_previous": "Previous Track",
    "volume_up": "Volume Up",
    "volume_down": "Volume Down",
    "volume_mute": "Mute",
    "screenshot": "Take Screenshot",
    "open_settings": "Open Windows Settings",
    "lock_pc": "Lock PC",
}

ACTION_DETAILS = {
    "open_app": "Launches a Windows executable and sends its icon to the phone.",
    "shortcut": "Triggers a keyboard shortcut such as ctrl+shift+esc.",
    "media_play_pause": "Sends the system media play/pause key.",
    "media_next": "Sends the system next track key.",
    "media_previous": "Sends the system previous track key.",
    "volume_up": "Raises system volume.",
    "volume_down": "Lowers system volume.",
    "volume_mute": "Toggles system mute.",
    "screenshot": "Captures a screenshot on the desktop.",
    "open_settings": "Opens Windows Settings.",
    "lock_pc": "Attempts to lock the PC.",
}
