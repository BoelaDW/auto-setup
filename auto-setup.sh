#!/usr/bin/env bash
# HACKERMAN'S APPIMAGE INSTALLER v1.0
# [ACCESSING MAINFRAME...]

set -e -o pipefail

# Directories
DEST="$HOME/AppImages"
ICONS="$HOME/.local/share/icons"
APPS="$HOME/.local/share/applications"
mkdir -p "$DEST" "$ICONS" "$APPS"

# App definitions: NAME|URL|ICON_URL|CATEGORY
declare -A SOFTWARE=(
    ["FreeCAD"]="https://github.com/FreeCAD/FreeCAD/releases/download/weekly-2025.10.31/FreeCAD_weekly-2025.10.31-Linux-x86_64-py311.AppImage|https://raw.githubusercontent.com/FreeCAD/FreeCAD/master/src/Gui/Icons/freecad.svg|Engineering"
    ["CNCJS"]="https://github.com/cncjs/cncjs/releases/download/v1.10.5/cncjs-app-1.10.5-linux-x86_64.AppImage|https://avatars.githubusercontent.com/u/25358834?s=200&v=4|Engineering"
    ["Cura"]="https://github.com/Ultimaker/Cura/releases/download/5.10.2/UltiMaker-Cura-5.10.2-linux-X64.AppImage|https://raw.githubusercontent.com/Ultimaker/Cura/master/resources/images/cura-icon.png|Graphics"
    ["Etcher"]="https://github.com/balena-io/etcher/releases/download/v1.19.25/balenaEtcher-1.19.25-x64.AppImage|https://raw.githubusercontent.com/balena-io/etcher/master/assets/icon.png|Utility"
    ["Inkscape"]="https://inkscape.org/gallery/item/44616/Inkscape-091e20e-x86_64.AppImage|https://media.inkscape.org/static/images/inkscape-logo.svg|Graphics"
    ["Krita"]="https://download.kde.org/stable/krita/5.2.6/krita-5.2.6-x86_64.appimage|https://krita.org/wp-content/uploads/2019/03/krita-logo.svg|Graphics"
    ["OpenSCAD"]="https://files.openscad.org/snapshots/OpenSCAD-2025.10.28.ai22305-x86_64.AppImage|https://openscad.org/assets/img/logo.png|Engineering"
)

# Visual effects
print_slow() {
    echo -n "$1"
    for ((i=0; i<${#2}; i++)); do
        printf "%s" "${2:$i:1}"
        sleep 0.02
    done
    echo ""
}

hack_spinner() {
    local pid=$1
    local chars="⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏"
    while kill -0 $pid 2>/dev/null; do
        for ((i=0; i<${#chars}; i++)); do
            printf "\r\033[36m[%s]\033[0m " "${chars:$i:1}"
            sleep 0.08
        done
    done
    printf "\r\033[32m[✓]\033[0m "
}

glitch() {
    for _ in {1..3}; do
        printf "\r%s" "$(head -c 20 /dev/urandom | base64 | head -c 20)"
        sleep 0.05
    done
    printf "\r%-20s\r" ""
}

# Header
clear
echo ""
echo -e "\033[32m╔════════════════════════════════════════╗\033[0m"
echo -e "\033[32m║   H A C K E R M A N   I N S T A L L   ║\033[0m"
echo -e "\033[32m╚════════════════════════════════════════╝\033[0m"
echo ""
print_slow "\033[36m[>]\033[0m " "Initializing installation protocol..."
sleep 0.5
glitch
echo ""

# Menu
echo -e "\033[33m[1]\033[0m Install everything"
echo -e "\033[33m[2]\033[0m Choose specific apps"
echo -e "\033[33m[3]\033[0m Abort mission"
echo ""
read -p "[>] Select option: " choice

case $choice in
    1) SELECTED=("${!SOFTWARE[@]}") ;;
    2)
        echo ""
        i=1
        declare -A idx_map
        for name in "${!SOFTWARE[@]}"; do
            echo "[$i] $name"
            idx_map[$i]="$name"
            ((i++))
        done
        echo ""
        read -p "[>] Enter numbers (space-separated): " nums
        SELECTED=()
        for n in $nums; do
            [[ -n "${idx_map[$n]}" ]] && SELECTED+=("${idx_map[$n]}")
        done
        ;;
    3)
        echo -e "\033[31m[!] Mission aborted.\033[0m"
        exit 0
        ;;
    *)
        echo -e "\033[31m[!] Invalid input.\033[0m"
        exit 1
        ;;
esac

# Installation
NEEDS_REBOOT=false
echo ""
print_slow "\033[36m[>]\033[0m " "Beginning installation sequence..."
echo ""

for name in "${SELECTED[@]}"; do
    IFS="|" read -r url icon_url cat <<< "${SOFTWARE[$name]}"
    file="$DEST/$(basename "$url")"
    desktop="$APPS/${name// /_}.desktop"
    icon="$ICONS/${name// /_}.png"

    echo -e "\n\033[35m━━━ $name ━━━\033[0m"
    
    # Download app
    printf "\033[36m[>]\033[0m Downloading..."
    (curl -L -o "$file" "$url" &>/dev/null) &
    hack_spinner $! || true
    echo "done"
    
    if [[ ! -f "$file" ]]; then
        echo -e "\033[31m[!] Download failed\033[0m"
        continue
    fi
    chmod +x "$file" || true

    # Download icon
    if [[ -n "$icon_url" ]]; then
        printf "\033[36m[>]\033[0m Fetching icon..."
        (curl -L -o "$icon" "$icon_url" &>/dev/null) &
        hack_spinner $! || true
        echo "done"
        [[ ! -f "$icon" ]] && icon="application-x-executable"
    else
        icon="application-x-executable"
    fi

    # Create launcher
    cat > "$desktop" <<EOF
[Desktop Entry]
Name=$name
Exec=$file
Icon=$icon
Type=Application
Categories=$cat;
Terminal=false
EOF
    chmod +x "$desktop"
    echo -e "\033[32m[✓]\033[0m Installed: $name"

    # Serial access for CNCJS
    if [[ "$name" == "CNCJS" ]]; then
        echo -e "\033[33m[>]\033[0m Configuring serial access..."
        for grp in dialout tty uucp; do
            if getent group "$grp" &>/dev/null; then
                sudo usermod -aG "$grp" "$USER" 2>/dev/null && \
                echo -e "    \033[32m[✓]\033[0m Added to $grp group" || true
                NEEDS_REBOOT=true
            fi
        done
    fi
done

# Finish
update-desktop-database "$APPS" &>/dev/null || true
echo ""
glitch
echo -e "\033[32m╔════════════════════════════════════════╗\033[0m"
echo -e "\033[32m║       I N S T A L L   C O M P L E T E  ║\033[0m"
echo -e "\033[32m╚════════════════════════════════════════╝\033[0m"
echo ""

if [[ "$NEEDS_REBOOT" == true ]]; then
    echo -e "\033[33m[!]\033[0m Reboot required for serial access"
    read -p "[>] Reboot now? [y/N]: " ans
    if [[ "$ans" =~ ^[Yy]$ ]]; then
        echo -e "\033[31m[!]\033[0m Rebooting in 3..."
        sleep 3
        sudo reboot
    fi
fi

echo -e "\033[36m[>]\033[0m Apps installed to: $DEST"
echo ""