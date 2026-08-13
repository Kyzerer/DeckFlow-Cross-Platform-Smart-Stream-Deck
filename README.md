<p align="center">
  <img src="image/banner.png" alt="DeckFlow Banner" width="100%" style="border-radius: 8px;" />
</p>

# DeckFlow 📱💻
> **A Cross-Platform DIY Stream Deck & System Controller**

DeckFlow is a custom DIY Stream Deck solution that allows you to control your Windows PC remotely from a mobile device. Built with a **Python Desktop Agent** and a **Flutter Mobile App**, it enables live PC metric streaming and triggers customizable buttons mapped to system tasks, application shortcuts, volume controls, and key macros.

---

## 📸 Screenshots & Interface

### Desktop Agent Dashboard
<p align="left">
  <img src="image/desktop_dashboard.png" alt="Desktop Dashboard" width="70%"/>
</p>

### Mobile Controller App
<p align="left">
  <img src="image/mobile_screenshot_1.jpeg" alt="Mobile App Screenshot 1" width="28%" />
  <img src="image/mobile_screenshot_2.jpeg" alt="Mobile App Screenshot 2" width="28%" />
  <img src="image/mobile_screenshot_3.jpeg" alt="Mobile App Screenshot 3" width="28%" />
</p>

---

## ⚡ Core Features

*   **Real-Time Performance Streaming:** Live feed of PC statistics including CPU %, RAM %, CPU temperature (°C), local IP, battery life, and screen refresh rate (FPS).
*   **Customizable Button Grids:** Place action buttons in a grid, customize labels, layout positions, background colors, and assign base64 or custom icon assets.
*   **Dynamic Configuration Profiles:** Switch profiles (e.g., Gaming, Work, Streaming) instantly from the mobile app to swap out button layouts on the fly.
*   **Powerful Action Mapping:**
    *   **Media Actions:** Play, pause, volume up/down, mute, skip forward/backward.
    *   **System Actions:** Take screenshots, lock PC, open Settings.
    *   **Application Launcher:** Open specific applications directly via path/.exe.
    *   **Custom Shortcuts/Macros:** Simulate standard shortcut keys (e.g., `Ctrl+Shift+Esc`) or type text macros.
*   **Secure Authentication:** Checks matches of authenticated Firebase users between the desktop agent and mobile app to prevent unauthorized control of your PC on shared local networks.
*   **Instant Local Network Connection:** Connects directly over local Wi-Fi via WebSocket channel with auto-reconnection fallback.

---

## 🏗️ Architecture

```
                       +-------------------------+
                       |   Flutter Mobile App    | (Client)
                       | (Riverpod, SQLite, Auth) |
                       +------------+------------+
                                    |
                                    | (WebSocket Port 8765)
                                    v
                       +------------+------------+
                       |  Python Desktop Agent   | (Server)
                       | (websockets, pyautogui)  |
                       +-------------------------+
```

*   **Desktop Agent (Python):** Listens on port `8765` for incoming client connections, runs performance monitors using `psutil`/`wmi`, and automates inputs via `pyautogui`/`keyboard`/`mouse`. Includes a CustomTkinter control panel and a system tray presence (`pystray`).
*   **Mobile Client (Flutter):** Connects to the agent using the local IP. Uses local `sqflite` database for saving profile settings, Riverpod for state management, and Firebase for authorization matching.

---

## 🚀 Installation & Setup

### Option 1: Quick Start (Pre-compiled Releases)
If you do not wish to compile the code from source, you can find the pre-built packages in the [installation apk&exe](./installation%20apk%26exe) directory:
1.  **Windows Agent:** Run the setup installer [deckflow_installer.exe](./installation%20apk%26exe/deckflow_installer.exe).
2.  **Android App:** Download and install [deckflow_mobile_android.apk](./installation%20apk%26exe/deckflow_mobile_android.apk) directly on your device.


---

### Option 2: Running from Source

#### 1. Setup the Desktop Agent (Python)
Requirements: **Python 3.10+** (on Windows)

1.  Navigate to the agent directory:
    ```bash
    cd deckflow_agent
    ```
2.  Install the required dependencies:
    ```bash
    pip install -r requirements.txt
    ```
3.  Run the Desktop Agent:
    ```bash
    python main.py
    ```
    *This launches the system tray service and shows the dashboard panel.*

#### 2. Setup the Mobile App (Flutter)
Requirements: **Flutter SDK**

1.  Navigate to the mobile app directory:
    ```bash
    cd deckflow
    ```
2.  Fetch project packages:
    ```bash
    flutter pub get
    ```
3.  Run on your connected Android/iOS device:
    ```bash
    flutter run
    ```

---

## 🔒 Firebase Configuration (Optional)
This project uses Firebase for secure account-matching. To set up your own Firebase project:
1.  Create a Firebase project at [Firebase Console](https://console.firebase.google.com/).
2.  Configure Email/Password authentication.
3.  Replace the Firebase configuration keys in Flutter (`google-services.json` / `GoogleService-Info.plist`).
4.  Specify your configurations in the desktop agent's dashboard to complete the handshake pairing.

---

## 📄 License
This project is open-source and available under the MIT License.
