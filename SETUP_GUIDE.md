# Agent Cypher: Complete Setup & Usage Guide

This guide will walk you through setting up **Agent Cypher** to ensure all features—intelligent planning, device automation, creative generation, and wake word detection—work correctly.

---

## 1. Prerequisites
Before starting, ensure you have the following installed on your development machine:
- **Flutter SDK**: version 3.10.3 (or compatible 3.10.x).
- **Java JDK**: version 17 (required for the Android build).
- **Android Studio**: With Android SDK 34 and Command Line Tools installed.
- **Git**: For version control and GitHub Actions.

---

## 2. Project Initialization
1. **Extract the Project**: Unzip `agent_cypher_final_v3.zip`.
2. **Install Dependencies**: Open your terminal in the `private-agent-main` folder and run:
   ```bash
   flutter pub get
   ```
3. **Check Android Setup**: Ensure the `local.properties` file in the `android/` folder points to your correct Android SDK path.

---

## 3. Configuring AI Providers (API Keys)
To enable Image/Video generation and Web Search, you must add your API keys inside the app:
1. **Run the App**: Launch the app on your Android device or emulator.
2. **Go to Settings**: Open the sidebar (left) and tap **Settings**.
3. **Add Provider**: Tap **"ADD PROVIDER"**.
4. **Enter Details**:
   - **Name**: e.g., "OpenAI" or "Anthropic".
   - **Base URL**: e.g., `https://api.openai.com/v1`.
   - **Model**: e.g., `gpt-4-turbo`.
   - **API Key**: Paste your secret key here.
5. **Switching**: You can add multiple providers and tap on them to switch models instantly.

---

## 4. Wake Word Setup ("Yo Cypher")
The app is pre-configured with the `DaVoice` native wake word engine.
1. **Model Files**: Ensure your `.dm` model files are in `assets/models/`.
2. **License Key**: The current license key is in `MainActivity.kt`. If it expires, update the `license` string in the `startListening` method.
3. **Activation**: The wake word starts listening automatically once you complete the onboarding. When detected, the assistant will wake up and ask how to help.

---

## 5. Building the APK
### Method A: Local Build
Run the following command to generate the release APK:
```bash
flutter build apk --release --no-tree-shake-icons
```
The file will be at `build/app/outputs/flutter-apk/app-release.apk`.

### Method B: GitHub Actions (Automated)
1. Push the code to a **GitHub Repository**.
2. Go to the **Actions** tab on GitHub.
3. The "Flutter Build APK" workflow will trigger automatically.
4. Once finished, download the APK from the **Artifacts** section of the run.

---

## 6. Granting Critical Permissions
For device control (installing apps, downloading files, login automation) to work, you **MUST** enable these on your Android device:
- **Accessibility Service**: Go to `Settings > Accessibility > Installed Apps > Agent Cypher Screen Control` and turn it **ON**.
- **Display Over Other Apps**: Allow the app to draw overlays for the floating assistant UI.
- **Storage/Media Access**: Required for downloading songs and saving code files.
- **Microphone**: Required for wake word and voice commands.

---

## 7. How to Use Advanced Features

### A. Intelligent Planning (e.g., "Make a Tetris Game")
1. Type or say: *"Make a Tetris game using HTML and JS."*
2. **Wait for Plan**: The agent will generate a multi-step plan (Code Generation -> File Creation -> Deployment).
3. **Approve**: Review the steps and tap **PROCEED**.
4. **Check Notifications**: Watch the right sidebar for real-time progress.
5. **Result**: The files will be saved to your device's internal storage under `AgentProjects/Tetris`.

### B. Device Automation (e.g., "Download PUBG")
1. Type: *"Download PUBG and login with my current email."*
2. **Execution**: The agent will search for the APK, download it, trigger the installer, and use Accessibility services to automate the login screen.
3. **Cancel**: If you change your mind, tap the **Cancel** button in the notification panel to stop the process.

### C. Media Downloading
1. Type: *"Download the song [Song Name] as an MP3."*
2. The agent will browse the web, find a valid source, and download it directly to your `Music` folder.

---

## 8. Troubleshooting Build Errors
If you encounter errors during `flutter build apk`:
1. **Clean Project**: Run `flutter clean`.
2. **Check Gradle**: Ensure you are using Gradle 8.5 and JDK 17.
3. **Dependency Conflict**: If a library gives errors, check `pubspec.yaml` for version mismatches. The current file is optimized for stability.
