#!/bin/sh

set -u

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OUT_DIR="$SCRIPT_DIR/lists"
TMP_DIR="/tmp/build_lists_$$"
HEADER_COMMENT="#Lists are compiled from https://github.com/itdoginfo/allow-domains"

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

# Аргументы: <имя_файла_без_пути> <url_доменов_или_пусто> <url_подсетей_или_пусто>
build_list() {
    filename="$1"
    domains_url="$2"
    subnets_url="$3"

    target_file="$OUT_DIR/$filename"
    merged_raw="$TMP_DIR/merged.raw"
    : > "$merged_raw"

    if [ -n "$domains_url" ]; then
        part_dom="$TMP_DIR/dom.part"
        if fetch_url "$domains_url" "$part_dom"; then
            cat "$part_dom" >> "$merged_raw"
            printf '\n' >> "$merged_raw"
        else
            echo "Предупреждение: не удалось скачать домены для $filename ($domains_url)" >&2
        fi
    fi

    if [ -n "$subnets_url" ]; then
        part_sub="$TMP_DIR/sub.part"
        if fetch_url "$subnets_url" "$part_sub"; then
            cat "$part_sub" >> "$merged_raw"
            printf '\n' >> "$merged_raw"
        else
            echo "Предупреждение: не удалось скачать подсети для $filename ($subnets_url)" >&2
        fi
    fi

    if [ ! -s "$merged_raw" ]; then
        echo "Пропущено: для $filename нет данных" >&2
        return 0
    fi

    # Убираем \r, пробелы по краям, пустые строки и дубликаты (сохраняя порядок),
    # затем добавляем заголовок в первую строку итогового файла
    {
        printf '%s\n' "$HEADER_COMMENT"
        tr -d '\r' < "$merged_raw" \
            | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' \
            | awk 'NF && !seen[$0]++ { print }'
    } > "$target_file"

    lines_count=$(wc -l < "$target_file" | tr -d ' ')
    echo "Готово: $target_file ($lines_count строк)"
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
