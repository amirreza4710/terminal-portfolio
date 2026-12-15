#!/usr/bin/env bash
set -euo pipefail

# Lightweight native HTML structural validator (zero Node/Python dependencies).
# Verifies DOCTYPE, <html lang>, <meta charset>, balanced <script>/<style> tags,
# and duplicate id attributes.

if [ "$#" -eq 0 ]; then
    exit 0
fi

status=0

for file in "$@"; do
    if [ ! -f "$file" ]; then
        continue
    fi

    if ! awk -v filename="$file" '
        function scan_html_segment(seg, line_no,    s, lower_s, pos, tag_end, attr) {
            lower_s = tolower(seg)

            if (!has_doctype && lower_s ~ /<!doctype[[:space:]]+html[[:space:]]*>/) {
                has_doctype = 1
            }

            # Accumulate and inspect <html ...> across multi-line tag spans
            s = lower_s
            while (length(s) > 0) {
                if (in_html_tag) {
                    pos = index(s, ">")
                    if (pos > 0) {
                        html_tag_buf = html_tag_buf " " substr(s, 1, pos)
                        if (html_tag_buf ~ /<html([^>]*[[:space:]])lang[[:space:]]*=/) {
                            has_html_lang = 1
                        }
                        in_html_tag = 0
                        html_tag_buf = ""
                        s = substr(s, pos + 1)
                    } else {
                        html_tag_buf = html_tag_buf " " s
                        s = ""
                    }
                } else if (match(s, /<html([[:space:]>]|$)/)) {
                    s = substr(s, RSTART)
                    in_html_tag = 1
                    html_tag_buf = ""
                } else {
                    break
                }
            }

            # Accumulate and inspect <meta ...> across multi-line tag spans
            s = lower_s
            while (length(s) > 0) {
                if (in_meta_tag) {
                    pos = index(s, ">")
                    if (pos > 0) {
                        meta_tag_buf = meta_tag_buf " " substr(s, 1, pos)
                        if (meta_tag_buf ~ /<meta([^>]*[[:space:]])charset[[:space:]]*=/) {
                            has_meta_charset = 1
                        }
                        in_meta_tag = 0
                        meta_tag_buf = ""
                        s = substr(s, pos + 1)
                    } else {
                        meta_tag_buf = meta_tag_buf " " s
                        s = ""
                    }
                } else if (match(s, /<meta([[:space:]>]|$)/)) {
                    s = substr(s, RSTART)
                    in_meta_tag = 1
                    meta_tag_buf = ""
                } else {
                    break
                }
            }

            # Check duplicate id="..." attributes in HTML markup
            s = seg
            while (match(s, /[[:space:]]id="[^"]+"/)) {
                attr = substr(s, RSTART, RLENGTH)
                sub(/^[[:space:]]+id="/, "", attr)
                sub(/"$/, "", attr)
                if (attr in seen_ids) {
                    printf "ERROR: %s:%d: Duplicate id=\"%s\" (first seen at line %d)\n", filename, line_no, attr, seen_ids[attr] > "/dev/stderr"
                    err = 1
                } else {
                    seen_ids[attr] = line_no
                }
                s = substr(s, RSTART + RLENGTH)
            }
        }

        BEGIN {
            has_doctype = 0
            has_html_lang = 0
            has_meta_charset = 0
            in_html_tag = 0
            html_tag_buf = ""
            in_meta_tag = 0
            meta_tag_buf = ""
            in_script = 0
            in_style = 0
            script_open = 0
            script_close = 0
            style_open = 0
            style_close = 0
            err = 0
        }
        {
            rest = $0
            while (length(rest) > 0) {
                lower_rest = tolower(rest)

                if (in_script) {
                    if (match(lower_rest, /<\/script[[:space:]]*>/)) {
                        script_close++
                        in_script = 0
                        rest = substr(rest, RSTART + RLENGTH)
                    } else {
                        break
                    }
                } else if (in_style) {
                    if (match(lower_rest, /<\/style[[:space:]]*>/)) {
                        style_close++
                        in_style = 0
                        rest = substr(rest, RSTART + RLENGTH)
                    } else {
                        break
                    }
                } else {
                    best_pos = 0
                    best_len = 0
                    best_kind = ""

                    if (match(lower_rest, /<script([[:space:]>]|$)/)) {
                        best_pos = RSTART
                        best_len = RLENGTH
                        best_kind = "script_open"
                    }
                    if (match(lower_rest, /<style([[:space:]>]|$)/)) {
                        if (best_pos == 0 || RSTART < best_pos) {
                            best_pos = RSTART
                            best_len = RLENGTH
                            best_kind = "style_open"
                        }
                    }
                    if (match(lower_rest, /<\/script[[:space:]]*>/)) {
                        if (best_pos == 0 || RSTART < best_pos) {
                            best_pos = RSTART
                            best_len = RLENGTH
                            best_kind = "script_close"
                        }
                    }
                    if (match(lower_rest, /<\/style[[:space:]]*>/)) {
                        if (best_pos == 0 || RSTART < best_pos) {
                            best_pos = RSTART
                            best_len = RLENGTH
                            best_kind = "style_close"
                        }
                    }

                    if (best_pos == 0) {
                        scan_html_segment(rest, NR)
                        break
                    }

                    if (best_pos > 1) {
                        scan_html_segment(substr(rest, 1, best_pos - 1), NR)
                    }

                    if (best_kind == "script_open") {
                        script_open++
                        in_script = 1
                    } else if (best_kind == "style_open") {
                        style_open++
                        in_style = 1
                    } else if (best_kind == "script_close") {
                        script_close++
                    } else if (best_kind == "style_close") {
                        style_close++
                    }

                    rest = substr(rest, best_pos + best_len)
                }
            }
        }
        END {
            if (!has_doctype) {
                printf "ERROR: %s is missing a <!DOCTYPE html> declaration.\n", filename > "/dev/stderr"
                err = 1
            }
            if (!has_html_lang) {
                printf "ERROR: %s is missing a lang attribute on <html>.\n", filename > "/dev/stderr"
                err = 1
            }
            if (!has_meta_charset) {
                printf "ERROR: %s is missing a <meta charset=...> declaration.\n", filename > "/dev/stderr"
                err = 1
            }
            if (script_open != script_close) {
                printf "ERROR: %s: Unbalanced <script> tags (open=%d, close=%d)\n", filename, script_open, script_close > "/dev/stderr"
                err = 1
            }
            if (style_open != style_close) {
                printf "ERROR: %s: Unbalanced <style> tags (open=%d, close=%d)\n", filename, style_open, style_close > "/dev/stderr"
                err = 1
            }
            exit err
        }
    ' "$file"; then
        status=1
    fi
done

exit "$status"
