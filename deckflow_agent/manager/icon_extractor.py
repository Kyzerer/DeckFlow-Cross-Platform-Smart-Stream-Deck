import base64
import logging
import os
from io import BytesIO
from PIL import Image
import win32ui
import win32gui
import win32con
import win32api

logger = logging.getLogger(__name__)


def extract_icon_from_exe(exe_path: str, size: int = 64) -> str | None:
    """
    Extracts the icon from a Windows .exe file and returns it
    as a base64-encoded PNG string.

    WHY BASE64:
    We need to send icons over WebSocket as text (JSON).
    Base64 encodes binary image data as ASCII text — standard
    approach for embedding images in JSON/APIs.

    Returns None if extraction fails (app has no icon).
    """
    try:
        # ExtractIconEx pulls the icon resource from the .exe file.
        large, small = win32gui.ExtractIconEx(exe_path, 0)
        if not large:
            logger.warning(f"No icon found in {exe_path}")
            return None

        # Use the large icon (better quality).
        hicon = large[0]

        # Get icon dimensions.
        icon_info = win32gui.GetIconInfo(hicon)
        bmp = win32gui.GetObject(icon_info[4])
        width = bmp.bmWidth
        height = abs(bmp.bmHeight)

        # Create a device context to draw the icon into.
        hdc = win32ui.CreateDCFromHandle(win32gui.GetDC(0))
        mem_dc = hdc.CreateCompatibleDC()
        bmp_obj = win32ui.CreateBitmap()
        bmp_obj.CreateCompatibleBitmap(hdc, width, height)
        mem_dc.SelectObject(bmp_obj)

        # Fill white background, draw icon.
        mem_dc.FillSolidRect((0, 0, width, height), win32api.RGB(0, 0, 0))
        win32gui.DrawIconEx(
            mem_dc.GetSafeHdc(), 0, 0, hicon,
            width, height, 0, None, win32con.DI_NORMAL
        )

        # Convert to PIL Image.
        bmp_str = bmp_obj.GetBitmapBits(True)
        img = Image.frombuffer(
            'RGBA', (width, height), bmp_str, 'raw', 'BGRA', 0, 1
        )
        img = img.resize((size, size), Image.LANCZOS)

        # Encode to base64 PNG.
        buffer = BytesIO()
        img.save(buffer, format='PNG')
        b64 = base64.b64encode(buffer.getvalue()).decode('utf-8')

        # Cleanup.
        win32gui.DestroyIcon(hicon)
        if small:
            win32gui.DestroyIcon(small[0])
        mem_dc.DeleteDC()
        win32gui.ReleaseDC(0, hdc.GetSafeHdc())

        logger.info(f"Icon extracted from {os.path.basename(exe_path)}")
        return b64

    except Exception as e:
        logger.error(f"Icon extraction failed for {exe_path}: {e}")
        return None