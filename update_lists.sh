#!/bin/sh

set -u

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OUT_DIR="$SCRIPT_DIR/lists"
TMP_DIR="/tmp/build_lists_$$"
HEADER_COMMENT="#Lists are compiled from https://github.com/itdoginfo/allow-domains"
USER_COMMENT="#User added"

mkdir -p "$OUT_DIR" "$TMP_DIR"

cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT INT TERM

fetch_url() {
    url="$1"
    dest="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL --connect-timeout 15 --max-time 60 "$url" -o "$dest"
    elif command -v wget >/dev/null 2>&1; then
        wget -q -T 20 -O "$dest" "$url"
    else
        echo "Ошибка: не найдены ни curl, ни wget" >&2
        return 1
    fi
}

clean_lines() {
    tr -d '\r' \
        | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' \
        | awk 'NF && !seen[$0]++ { print }'
}

# Ищет пользовательский файл <имя_без_lst>.txt рядом с выходными файлами в $OUT_DIR
find_user_list() {
    lst_name="$1"
    base_name="${lst_name%.lst}"
    lower_name="$(printf '%s' "$base_name" | tr '[:upper:]' '[:lower:]')"

    if [ -f "$OUT_DIR/$base_name.txt" ]; then
        printf '%s\n' "$OUT_DIR/$base_name.txt"
        return 0
    fi

    if [ "$lower_name" != "$base_name" ] && [ -f "$OUT_DIR/$lower_name.txt" ]; then
        printf '%s\n' "$OUT_DIR/$lower_name.txt"
        return 0
    fi

    return 1
}

# Аргументы: <имя_файла_без_пути> <url_доменов_или_пусто> <url_подсетей_или_пусто>
build_list() {
    filename="$1"
    domains_url="$2"
    subnets_url="$3"

    target_file="$OUT_DIR/$filename"
    base_stream="$TMP_DIR/base.stream"
    user_stream="$TMP_DIR/user.stream"
    : > "$base_stream"
    : > "$user_stream"

    if [ -n "$domains_url" ]; then
        part_dom="$TMP_DIR/dom.part"
        if fetch_url "$domains_url" "$part_dom"; then
            cat "$part_dom" >> "$base_stream"
            printf '\n' >> "$base_stream"
        else
            echo "Предупреждение: не удалось скачать домены для $filename ($domains_url)" >&2
        fi
    fi

    if [ -n "$subnets_url" ]; then
        part_sub="$TMP_DIR/sub.part"
        if fetch_url "$subnets_url" "$part_sub"; then
            cat "$part_sub" >> "$base_stream"
            printf '\n' >> "$base_stream"
        else
            echo "Предупреждение: не удалось скачать подсети для $filename ($subnets_url)" >&2
        fi
    fi

    cleaned_base="$(clean_lines < "$base_stream")"

    user_file="$(find_user_list "$filename" || true)"
    has_user=0
    if [ -n "$user_file" ] && [ -s "$user_file" ]; then
        cleaned_user="$(clean_lines < "$user_file")"
        if [ -n "$cleaned_user" ]; then
            {
                printf '%s\n' "$USER_COMMENT"
                printf '%s\n' "$cleaned_user"
            } > "$user_stream"
            has_user=1
        fi
    fi

    if [ -z "$cleaned_base" ] && [ "$has_user" -eq 0 ]; then
        echo "Пропущено: для $filename нет данных" >&2
        return 0
    fi

    # Единый проход awk для сквозной дедупликации между базовым списком и пользовательским файлом
    {
        printf '%s\n' "$HEADER_COMMENT"
        if [ -n "$cleaned_base" ]; then
            printf '%s\n' "$cleaned_base"
        fi
        if [ "$has_user" -eq 1 ]; then
            cat "$user_stream"
        fi
    } | awk -v user_hdr="$USER_COMMENT" '
        $0 == user_hdr { print; next }
        !seen[$0]++ { print }
    ' > "$target_file"

    lines_count=$(wc -l < "$target_file" | tr -d ' ')
    if [ "$has_user" -eq 1 ]; then
        echo "Готово: $target_file ($lines_count строк, подключён $(basename "$user_file"))"
    else
        echo "Готово: $target_file ($lines_count строк)"
    fi
}

build_list "Russia-inside.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/main/Russia/inside-raw.lst" \
    ""

build_list "Russia-outside.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/main/Russia/outside-raw.lst" \
    ""

build_list "Ukraine.lst" \
    "" \
    ""

build_list "Anime.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Categories/anime.lst" \
    ""

build_list "Block.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Categories/block.lst" \
    ""

build_list "GeoBlock.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Categories/geoblock.lst" \
    ""

build_list "News.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Categories/news.lst" \
    ""

build_list "Porn.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Categories/porn.lst" \
    ""

build_list "H.O.D.C.A.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Categories/hodca.lst" \
    ""

build_list "Cloudflare.lst" \
    "" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Subnets/IPv4/cloudflare.lst"

build_list "Discord.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Services/discord.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Subnets/IPv4/discord.lst"

build_list "HDRezka.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Services/hdrezka.lst" \
    ""

build_list "Meta.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Services/meta.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Subnets/IPv4/meta.lst"

build_list "Telegram.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Services/telegram.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Subnets/IPv4/telegram.lst"

build_list "Tik-Tok.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Services/tiktok.lst" \
    ""

build_list "Twitter.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Services/twitter.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Subnets/IPv4/twitter.lst"

build_list "YouTube.lst" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Services/youtube.lst" \
    ""

build_list "Google_Meet.lst" \
    "" \
    "https://raw.githubusercontent.com/itdoginfo/allow-domains/refs/heads/main/Subnets/IPv4/google_meet.lst"

build_list "Gemini.lst" \
    "" \
    ""
