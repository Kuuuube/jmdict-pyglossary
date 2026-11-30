#!/bin/bash

mkdir -p data
mkdir -p dst
mkdir -p tmp

python -m venv .venv
source .venv/bin/activate
pip install pyglossary lxml python-idzip tqdm

function refresh_source () {
    local source="$1"
    local target="data/$source"
    local yesterday=$(( $(date '+%s') - 86400 ))
    if [[ -s "$target" ]] && [[ "$yesterday" -le $(date -r "$target" '+%s') ]]; then
        return
    fi

    # Keep the previous source intact until download and decompression succeed.
    # A failed gunzip redirect must never leave an empty file in the cache.
    local work
    work=$(mktemp -d "data/.download.XXXXXX")
    if ! wget --timeout=30 --tries=3 -O "$work/source.gz" "https://www.edrdg.org/pub/Nihongo/$source.gz"; then
        rm -rf "$work"
        echo "Failed to download $source" >&2
        return 1
    fi
    if ! gunzip -c "$work/source.gz" > "$work/source" || [[ ! -s "$work/source" ]]; then
        rm -rf "$work"
        echo "Invalid or empty compressed source: $source" >&2
        return 1
    fi
    mv "$work/source" "$target"
    rm -rf "$work"
}

function make_dict () {
    local input_name=$1 output_name=$2 read_format=$3 write_format=$4

    mkdir -p tmp/${output_name}_${write_format}
    pyglossary data/${input_name} tmp/${output_name}_${write_format}/${output_name}_${write_format} --read-format=${read_format} --write-format=${write_format}
    zip -jr dst/${output_name}_${write_format}.zip tmp/${output_name}_${write_format}
}

refresh_source "JMdict_e_examp"
make_dict "JMdict_e_examp" "JMdict_english_with_examples" "JMDict" "Stardict"

refresh_source "JMdict_e"
make_dict "JMdict_e" "JMdict_english" "JMDict" "Stardict"

refresh_source "JMnedict.xml"
make_dict "JMnedict.xml" "JMnedict" "JMnedict" "Stardict"
