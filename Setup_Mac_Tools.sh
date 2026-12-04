#!/usr/bin/env zsh
set -e

echo "=== GarageOS Mac Toolchain Setup (Android + iOS in VS Code) ==="

# 1. Check disk space
FREE_GB=$(df -g ~ | tail -1 | awk '{print $4}')
echo "Free disk space: ${FREE_GB} GB"
if [ "$FREE_GB" -lt 20 ]; then
  echo "WARNING: Less than 20 GB free. Free up ~50 GB before installing Xcode + Android SDK."
  exit 1
fi

# 2. Homebrew
if ! command -v brew >/dev/null 2>&1; then
  echo "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# 3. Java 21 (for Android Gradle 9.2.1), Android CLI tools, and iOS tools (xcodegen + xcode-build-server for SweetPad)
echo "Installing Temurin JDK 21, Android command-line tools, XcodeGen, and xcode-build-server..."
brew install --cask temurin@21 android-commandlinetools
brew install xcodegen xcode-build-server xcbeautify

# 4. Configure Android SDK (Platform 36, Build-tools 36, Emulator + arm64 system image)
export JAVA_HOME=$(/usr/libexec/java_home -v 21)
export ANDROID_HOME="$HOME/Library/Android/sdk"
mkdir -p "$ANDROID_HOME"
yes | sdkmanager --sdk_root="$ANDROID_HOME" --licenses || true
sdkmanager --sdk_root="$ANDROID_HOME" \
  "platform-tools" \
  "platforms;android-36" \
  "build-tools;36.0.0" \
  "emulator" \
  "system-images;android-35;google_apis;arm64-v8a"

# Create Pixel_8 AVD if not present
if ! avdmanager list avd | grep -q "Pixel_8"; then
  echo "no" | avdmanager create avd -n Pixel_8 -k "system-images;android-35;google_apis;arm64-v8a" -d pixel_8
fi

# 5. Switch active developer directory to Xcode if installed
if [ -d "/Applications/Xcode.app" ]; then
  echo "Switching xcode-select to /Applications/Xcode.app..."
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
  sudo xcodebuild -license accept || true
  cd "$(dirname "$0")/iOS_App"
  xcodegen generate
  echo "Generated iOS_App/Car_Services.xcodeproj"
else
  echo "NOTE: Xcode.app not found in /Applications yet. Install Xcode from the Mac App Store, then run:"
  echo "  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
  echo "  cd iOS_App && xcodegen generate"
fi

# 6. Install VS Code extensions
CODE_BIN="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
if [ -x "$CODE_BIN" ]; then
  "$CODE_BIN" --install-extension sweetpad.sweetpad || true
  "$CODE_BIN" --install-extension swiftlang.swift-vscode || true
  "$CODE_BIN" --install-extension fwcd.kotlin || true
  "$CODE_BIN" --install-extension vscjava.vscode-gradle || true
fi

echo ""
echo "=== Done! Add these to ~/.zshrc if not already present ==="
echo 'export JAVA_HOME=$(/usr/libexec/java_home -v 21)'
echo 'export ANDROID_HOME="$HOME/Library/Android/sdk"'
echo 'export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"'
