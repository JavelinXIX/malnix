# Apply the Malnix wallpaper to Xfce's monitor/workspace backdrop settings.
wallpaper=$1

set_property() {
  local path=$1 type=$2 value=$3
  if ! xfconf-query -c xfce4-desktop -p "$path" -s "$value" 2>/dev/null; then
    xfconf-query -c xfce4-desktop -p "$path" -n -t "$type" -s "$value"
  fi
}

declare -A backdrops=()
# xfdesktop may still be starting when this autostart entry runs.
# Discover configured monitors/workspaces, including non-X11 sessions.
for ((attempt=0; attempt<20; attempt++)); do
  while IFS= read -r property; do
    if [[ $property =~ ^(/backdrop/screen[0-9]+/monitor[^/]+/workspace[0-9]+)/ ]]; then
      backdrops["${BASH_REMATCH[1]}"]=1
    fi
  done < <(xfconf-query -c xfce4-desktop -l 2>/dev/null || true)
  if ((${#backdrops[@]} > 0)); then
    break
  fi
  sleep 1
done

# On a fresh X11 profile, the backdrop properties may not exist yet.
# Seed the active monitors and all configured workspaces, by connector name.
if [[ ${XDG_SESSION_TYPE:-} != wayland && -n ${DISPLAY:-} ]]; then
  workspaces=$(xfconf-query -c xfwm4 -p /general/workspace_count 2>/dev/null || true)
  if [[ ! $workspaces =~ ^[1-9][0-9]*$ ]]; then
    workspaces=1
  fi
  while read -r monitor; do
    [[ -n $monitor ]] || continue
    for ((workspace=0; workspace<workspaces; workspace++)); do
      backdrops["/backdrop/screen0/monitor${monitor}/workspace${workspace}"]=1
    done
  done < <(xrandr --listactivemonitors 2>/dev/null | awk 'NR > 1 { print $NF }')
fi

if ((${#backdrops[@]} == 0)); then
  echo "Malnix: no Xfce backdrop properties or active X11 monitors found." >&2
  exit 1
fi

for backdrop in "${!backdrops[@]}"; do
  set_property "$backdrop/last-image" string "$wallpaper"
  # Xfce image-style 5 = zoomed, preserving aspect ratio.
  set_property "$backdrop/image-style" int 5
done
