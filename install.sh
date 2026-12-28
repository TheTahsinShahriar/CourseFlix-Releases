#!/bin/sh
# Installs CourseFlix on a Mac or on Linux, or updates it:
#   curl -fsSL https://courseflix.tgclasses.com/app-files/install.sh | sh
set -eu

releases=https://courseflix.tgclasses.com/app-files

fail() {
  echo "$1" >&2
  exit 1
}

# The checksum of a file, from the list of the newest release
checksum() {
  tr -d ' \n\r' < "$work/apps.json" | grep -o "/$1\",\"sha256\":\"[0-9a-f]*\"" | head -n 1 | sed 's/.*:"//; s/"$//'
}

# Downloads a file of the release into the work folder and checks it
get() {
  sum=$(checksum "$1")
  [ -n "$sum" ] || fail "There is no CourseFlix for this computer yet."
  echo "Downloading CourseFlix..."
  curl -fL --progress-bar --retry 3 -o "$work/$1" "$releases/latest/$1"
  if command -v sha256sum > /dev/null; then found=$(sha256sum "$work/$1"); else found=$(shasum -a 256 "$work/$1"); fi
  [ "${found%% *}" = "$sum" ] || fail "The download is damaged. Run the command again."
}

# Asks the person, whose keyboard is not the input here, because the script itself comes in there. No answer means no
agrees() {
  { true < /dev/tty; } 2> /dev/null || return 1
  printf '%s [Y/n] ' "$1" > /dev/tty
  read -r answer < /dev/tty || return 1
  case $answer in [Nn]*) return 1 ;; esac
}

keep_in_dock() {
  if defaults read com.apple.dock persistent-apps 2> /dev/null | grep -q 'CourseFlix\.app'; then return; fi
  agrees "Keep CourseFlix in the Dock?" || return 0
  defaults write com.apple.dock persistent-apps -array-add "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>$1</string><key>_CFURLStringType</key><integer>0</integer></dict></dict></dict>" && killall Dock || true
}

# Only GNOME, as on Ubuntu and Fedora, has a list that a script can add to
keep_in_dash() {
  [ "$(id -u)" != 0 ] && command -v gsettings > /dev/null || return 0
  now=$(gsettings get org.gnome.shell favorite-apps 2> /dev/null) || return 0
  case $now in
    *"'$1'"*) return 0 ;;
    *"[]") new="['$1']" ;;
    \[*\]) new="${now%]}, '$1']" ;;
    *) return 0 ;;
  esac
  agrees "Keep CourseFlix in the dock, with your favourite apps?" || return 0
  gsettings set org.gnome.shell favorite-apps "$new" || true
}

install_mac() {
  get CourseFlix-Mac.zip
  folder=/Applications
  [ -w "$folder" ] || folder="$HOME/Applications"
  mkdir -p "$folder"
  ditto -x -k "$work/CourseFlix-Mac.zip" "$work/new"
  if pgrep -xq CourseFlix; then
    osascript -e 'quit app "CourseFlix"' > /dev/null 2>&1 || true
    sleep 3
    if pgrep -xq CourseFlix; then fail "Close CourseFlix, then run the command again."; fi
  fi
  is_new=yes
  [ ! -d "$folder/CourseFlix.app" ] || is_new=
  rm -rf "$folder/CourseFlix.app"
  mv "$work/new/CourseFlix.app" "$folder/CourseFlix.app"
  echo "Done. CourseFlix is in $folder."
  [ -z "$is_new" ] || keep_in_dock "$folder/CourseFlix.app"
  open "$folder/CourseFlix.app"
}

install_linux() {
  case $(uname -m) in
    x86_64) image=x86_64 deb=amd64 ;;
    aarch64 | arm64) image=aarch64 deb=arm64 ;;
    *) fail "There is no CourseFlix for this processor." ;;
  esac
  root=
  if [ "$(id -u)" != 0 ]; then root=sudo; fi
  if command -v apt-get > /dev/null && [ -n "$(apt-cache policy libwebkit2gtk-4.1-0 2> /dev/null | grep 'Candidate: [0-9]')" ]; then
    get "CourseFlix-$deb.deb"
    is_new=yes
    ! dpkg -s courseflix > /dev/null 2>&1 || is_new=
    # apt reads the file as a user of its own
    chmod 755 "$work"
    $root apt-get install -y "$work/CourseFlix-$deb.deb"
    echo "Done. CourseFlix is in the menu of your apps."
    [ -z "$is_new" ] || keep_in_dash courseflix.desktop
    return
  fi
  # The AppImage brings the app, but not what shows pages and plays videos
  if command -v dnf > /dev/null; then
    $root dnf install -y webkit2gtk4.1 gstreamer1-plugins-good gstreamer1-plugins-bad-free gstreamer1-plugin-libav fuse3
  elif command -v pacman > /dev/null; then
    $root pacman -S --needed --noconfirm webkit2gtk-4.1 gst-plugins-good gst-plugins-bad gst-libav fuse3
  elif command -v zypper > /dev/null; then
    $root zypper --non-interactive install libwebkit2gtk-4_1-0 gstreamer-plugins-good gstreamer-plugins-bad gstreamer-plugins-libav fuse3
  else
    echo "CourseFlix also needs WebKitGTK 4.1 and GStreamer with its good, bad and libav plugins. Install them if they are missing."
  fi
  get "CourseFlix-$image.AppImage"
  mkdir -p "$HOME/.local/bin"
  is_new=yes
  [ ! -e "$HOME/.local/bin/CourseFlix.AppImage" ] || is_new=
  mv "$work/CourseFlix-$image.AppImage" "$HOME/.local/bin/CourseFlix.AppImage"
  chmod 755 "$HOME/.local/bin/CourseFlix.AppImage"
  echo "Done. Start it once with ~/.local/bin/CourseFlix.AppImage, and it adds itself to the menu of your apps."
  # It shows there after that first start
  [ -z "$is_new" ] || keep_in_dash courseflix.desktop
}

# In a function, so that half of a script that did not load does nothing
main() {
  command -v curl > /dev/null || fail "Install curl first."
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  curl -fsSL --retry 3 -o "$work/apps.json" "$releases/apps.json"
  case $(uname -s) in
    Darwin) install_mac ;;
    Linux) install_linux ;;
    *) fail "This command is for Macs and Linux. The guide has one for Windows." ;;
  esac
}

main
