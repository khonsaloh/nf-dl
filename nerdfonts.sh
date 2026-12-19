#!/bin/sh

install_path="$HOME/.local/share/fonts"
api_url='https://api.github.com/repos/ryanoasis/nerd-fonts/releases/latest'
repo_url='https://github.com/ryanoasis/nerd-fonts/releases/download'
action="install"
direct_fonts=""

help() {
    cat <<EOF
Uso: $(basename "$0") [opciones]

Opciones:
  -i <fuentes>  Instalar fuentes directamente separadas por coma (ej. JetBrainsMono,FiraCode)
  -s            Instalar o gestionar fuentes a nivel de sistema (/usr/share/fonts)
  -u            Desinstalar fuentes seleccionadas con fzf
  -U            Actualizar solo las Nerd Fonts que tengan una versión nueva
  -l            Listar las Nerd Fonts instaladas y su versión
  -h            Mostrar esta ayuda
EOF
}

while getopts 'i:suUlh' OPT; do
    case $OPT in
        i) action="direct"; direct_fonts="$OPTARG" ;;
        s) install_path="/usr/share/fonts" ;;
        u) action="uninstall" ;;
        U) action="update" ;;
        l) action="list" ;;
        *) help; exit 0 ;;
    esac
done
shift $((OPTIND - 1))

# Verificar permisos si se usa -s
if [ "$install_path" = "/usr/share/fonts" ] && [ "$(id -u)" -ne 0 ] && [ "$action" != "list" ]; then
    echo "Error: usa 'sudo' junto con la opción -s."
    exit 1
fi

# Verificar dependencias (fzf solo se exige si no usas -i o -l)
for cmd in curl jq unzip fc-cache fc-list numfmt; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: falta la dependencia '$cmd'."
        exit 1
    fi
done

if [ "$action" = "install" ] || [ "$action" = "uninstall" ]; then
    if ! command -v fzf >/dev/null 2>&1; then
        echo "Error: falta la dependencia 'fzf'."
        exit 1
    fi
fi

mkdir -p "$install_path"

# --- LISTAR FUENTES INSTALADAS Y SU VERSIÓN ---
list_installed() {
    find "$install_path" -maxdepth 1 -mindepth 1 -type d | sort | while IFS= read -r dir; do
        name=$(basename "$dir")
        ver="desconocida"
        [ -f "$dir/.version" ] && ver=$(cat "$dir/.version")
        printf '%-25s (%s)\n' "$name" "$ver"
    done
}

if [ "$action" = "list" ]; then
    echo "Nerd Fonts instaladas en $install_path:"
    list_installed
    exit 0
fi

# --- DESINSTALAR (SELECCIÓN MÚLTIPLE) ---
if [ "$action" = "uninstall" ]; then
    selected=$(find "$install_path" -maxdepth 1 -mindepth 1 -type d -exec basename {} \; | sort | fzf -m \
        --prompt='Desinstalar [TAB: marcar | Ctrl-A: todas]: ' \
        --bind='ctrl-a:toggle-all' \
        --marker='✓ ')
    [ -n "$selected" ] || exit 0

    printf '%s\n' "$selected" | while IFS= read -r font_name; do
        [ -z "$font_name" ] && continue
        echo "Eliminando $font_name..."
        rm -rf "${install_path:?}/$font_name"
    done

    echo "Regenerando caché de fuentes..."
    fc-cache -f "$install_path"
    echo "¡Listo!"
    exit 0
fi

# --- PREPARAR DESCARGA (INSTALAR, DIRECTO O ACTUALIZAR) ---
download_dir=$(mktemp -d --suffix=_font)
trap '' TSTP
trap 'rm -rf "$download_dir" 2>/dev/null; exit 0' HUP INT TERM EXIT QUIT

curl -Ls "$api_url" -o "$download_dir/content.json" || { echo "No se pudo descargar el JSON de GitHub"; exit 1; }
tag=$(jq -r '.tag_name' "$download_dir/content.json")

if [ "$action" = "direct" ]; then
    # Convertir lista separada por comas a líneas con .zip
    fonts=$(printf '%s\n' "$direct_fonts" | tr ',' '\n' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//;s/\.zip$//;s/$/.zip/')
elif [ "$action" = "update" ]; then
    installed=$(find "$install_path" -maxdepth 1 -mindepth 1 -type d -exec basename {} \; | sort)
    if [ -z "$installed" ]; then
        echo "No hay fuentes instaladas en $install_path para actualizar."
        exit 0
    fi
    fonts=$(printf '%s\n' "$installed" | sed 's/$/.zip/')
else
    fonts=$(jq -r '.assets[] | select(.name | endswith(".zip")) | "\(.size)/\(.name)"' "$download_dir/content.json" | while IFS= read -r line; do
        printf '%s\t\t' "${line%%/*}" | numfmt --to=iec
        echo "${line##*/}"
    done | fzf -m \
        --prompt='Instalar [TAB: marcar | Ctrl-A: todas]: ' \
        --bind='ctrl-a:toggle-all' \
        --marker='✓ ' | awk '{print $NF}')
fi

[ -n "$fonts" ] || exit 0

printf '%s\n' "$fonts" | while IFS= read -r font; do
    [ -z "$font" ] && continue
    font_name="${font%.zip}"
    target_dir="$install_path/$font_name"
    current_ver=""
    [ -f "$target_dir/.version" ] && current_ver=$(cat "$target_dir/.version")

    # Comprobar si ya está instalada o actualizada
    if [ -d "$target_dir" ]; then
        if [ "$action" = "update" ] && [ "$current_ver" = "$tag" ]; then
            echo "$font_name ya está en la última versión ($tag)."
            continue
        elif [ "$action" != "update" ]; then
            echo "$font_name ya está instalada ($current_ver). Usa -U para actualizar."
            continue
        fi
    fi

    echo "Descargando $font ($tag)..."
    download="$repo_url/$tag/$font"
    if curl -L --progress-bar "$download" -o "$download_dir/$font"; then
        rm -rf "$target_dir"
        mkdir -p "$target_dir"
        unzip -qqo "$download_dir/$font" -d "$download_dir/extract_$font_name"
        find "$download_dir/extract_$font_name" \
            -type f \( -iname "*.ttf" -o -iname "*.otf" \) \
            ! -iname "*compatible*" \
            -exec cp {} "$target_dir/" \;
        # Guardar la versión instalada
        printf '%s\n' "$tag" > "$target_dir/.version"
    else
        echo "No se pudo descargar $font"
    fi
done

echo "Regenerando caché de fuentes..."
fc-cache -f "$install_path"
echo "¡Listo!"
