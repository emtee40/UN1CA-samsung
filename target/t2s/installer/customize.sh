# Global Variant
LOG "- Downloading BL_G996BXXSJHZC2_G996BXXSJHZC2_MQB107295216_REV01_user_low_ship_MULTI_CERT.tar.md5"
DOWNLOAD_FILE \
    "https://github.com/UN1CA/proprietary_vendor_samsung_exynos2100/releases/download/G996BXXSJHZC2_XEO_OXM/BL_G996BXXSJHZC2_G996BXXSJHZC2_MQB107295216_REV01_user_low_ship_MULTI_CERT.tar.md5" \
    "$TMP_DIR/BL_G996BXXSJHZC2_G996BXXSJHZC2_MQB107295216_REV01_user_low_ship_MULTI_CERT.tar.md5" || return 1
LOG "- Downloading CP_G996BXXSJHZA6_CP32677257_MQB105755316_REV01_user_low_ship_MULTI_CERT.tar.md5"
DOWNLOAD_FILE \
    "https://github.com/UN1CA/proprietary_vendor_samsung_exynos2100/releases/download/G996BXXSJHZC2_XEO_OXM/CP_G996BXXSJHZA6_CP32677257_MQB105755316_REV01_user_low_ship_MULTI_CERT.tar.md5" \
    "$TMP_DIR/CP_G996BXXSJHZA6_CP32677257_MQB105755316_REV01_user_low_ship_MULTI_CERT.tar.md5" || return 1

# Korean Variant
LOG "- Downloading BL_G996NKSSCHZA9_G996NKSSCHZA9_MQB107175103_REV01_user_low_ship_MULTI_CERT.tar.md5"
DOWNLOAD_FILE \
    "https://github.com/UN1CA/proprietary_vendor_samsung_exynos2100/releases/download/G996NKSSCHZA9_KOO_OKR/BL_G996NKSSCHZA9_G996NKSSCHZA9_MQB107175103_REV01_user_low_ship_MULTI_CERT.tar.md5" \
    "$TMP_DIR/BL_G996NKSSCHZA9_G996NKSSCHZA9_MQB107175103_REV01_user_low_ship_MULTI_CERT.tar.md5" || return 1
LOG "- Downloading CP_G996NKOSCHZA5_CP32602497_MQB105441439_REV01_user_low_ship_MULTI_CERT.tar.md5"
DOWNLOAD_FILE \
    "https://github.com/UN1CA/proprietary_vendor_samsung_exynos2100/releases/download/G996NKSSCHZA9_KOO_OKR/CP_G996NKOSCHZA5_CP32602497_MQB105441439_REV01_user_low_ship_MULTI_CERT.tar.md5" \
    "$TMP_DIR/CP_G996NKOSCHZA5_CP32602497_MQB105441439_REV01_user_low_ship_MULTI_CERT.tar.md5" || return 1

while IFS= read -r f; do
    FILE_NAME="$(basename "$f")"
    LOG "- Verifying $FILE_NAME"

    FILE_NAME="${FILE_NAME%.md5}"

    # Samsung stores the output of `md5sum` at the very end of the file
    LENGTH="32" # Length of MD5 hash
    LENGTH="$((LENGTH + 2))" # 2 whitespace chars
    LENGTH="$((LENGTH + ${#FILE_NAME}))" # File name without .md5 extension
    LENGTH="$((LENGTH + 1))" # 1 newline char

    STORED_HASH="$(tail -c "$LENGTH" "$f" | cut -d " " -f 1 -s)"
    if [ ! "$STORED_HASH" ] || [[ "${#STORED_HASH}" != "32" ]]; then
        LOG "\033[0;31m! Expected hash could not be parsed\033[0m"
        return 1
    fi

    CALCULATED_HASH="$(head -c-$LENGTH "$f" | md5sum | cut -d " " -f 1 -s)"

    if [[ "$STORED_HASH" != "$CALCULATED_HASH" ]]; then
        LOG "\033[0;31m! File is damaged\033[0m"
        return 1
    fi

    MODEL="$(echo "$FILE_NAME" | cut -c4-8 | sed 's/^/SM-/')"

    LOG "- Extracting $FILE_NAME"
    
    if [[ ! -d "$TMP_DIR/fw/$MODEL" ]]; then
        EVAL "mkdir -p \"$TMP_DIR/fw/$MODEL\""
    fi

    EVAL "cd \"$TMP_DIR/fw/$MODEL\"; tar -xf \"$f\"" || return 1
    EVAL "rm \"$f\"" || return 1
done < <(find "$TMP_DIR" -type f -name "*.md5")

while IFS= read -r f; do
    LOG "- Decompressing ${f#"$TMP_DIR"/}"
    EVAL "lz4 -d --rm \"$f\" \"${f%.lz4}\"" || return 1
done < <(find "$TMP_DIR" -type f -name "*.lz4")

while IFS= read -r f; do
    LOG "- Deleting ${f#"$TMP_DIR"/}"
    EVAL "rm -f \"$f\"" || return 1
done < <(find "$TMP_DIR" -type f -name "modem_debug.bin")

while IFS= read -r f; do
    LOG "- Patching ${f#"$TMP_DIR"/}"
    # https://android.googlesource.com/platform/system/core/+/refs/tags/android-15.0.0_r1/fastboot/fastboot.cpp#1129
    EVAL "printf \"\x03\" | dd of=\"$f\" bs=1 seek=123 count=1 conv=notrunc" || return 1
done < <(find "$TMP_DIR" -type f -name "vbmeta.img")

unset MODEL FILE_NAME LENGTH STORED_HASH CALCULATED_HASH
