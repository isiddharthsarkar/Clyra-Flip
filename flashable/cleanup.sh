#!/sbin/sh
# Speed-Up cleanup integrated into Clyra-Flip kernel flash.
# Based on Speed-Up-Module by Siddharth_Sarkar.
#
# Clears caches, Xiaomi debug dirs and empty media dirs.
# Backup trimming keeps only the 3 newest call/SMS/MIUI backups
# (disable with CLYRA_TRIM_BACKUPS=0).
#
# Optional environment:
#   CLYRA_TRIM_BACKUPS=0  keep all backups (default keeps 3 newest)
#   CLYRA_LOG             log path (default: /data/media/0/Download/Speed-Up-by-Siddharth_Sarkar.log)

LOG="${CLYRA_LOG:-/data/media/0/Download/Speed-Up-by-Siddharth_Sarkar.log}"

log() {
    echo "[$(date +"%H:%M:%S-%d/%m/%Y")]: $*" >> "$LOG" 2>/dev/null || true
}

# --- Measure cache size before clearing -------------------------------------
dirs=$(find /data -type d \( -name 'cache' -o -name 'code_cache' -o -name 'dalvik-cache' \
    -o -name 'package_cache' -o -name 'resource-cache' -o -name 'gallery_disk_cache' \) 2>/dev/null)
total_size=0
for dir in $dirs; do
    dir_size=$(du -ms "$dir" 2>/dev/null | awk '{print $1}')
    [ -n "${dir_size:-}" ] && total_size=$((total_size + dir_size))
done
log "Delete ${total_size}MB cache"

# --- Clear system cache -----------------------------------------------------
rm -rf /cache/* 2>/dev/null || true

# --- Clear app caches on /data ----------------------------------------------
find /data -type d \( -name 'resource-cache' -o -name 'package_cache' \
    -o -name 'dalvik-cache' -o -name 'code_cache' -o -name 'cache' \
    -o -name 'gallery_disk_cache' \) -exec rm -rf {} + 2>/dev/null || true

# --- Xiaomi / system debug leftovers on internal storage ---------------------
# (explicit paths: brace expansion is a bashism, recovery may run mksh/ash)
for m in /data/media/0 /data/media/10; do
    [ -d "$m" ] || continue
    find "$m" \( -name "com.xiaomi.bluetooth" -o -name "debug_log" \
        -o -name "BugReportCache" -o -name ".deleteRecord" -o -name ".UTSystemConfig" \
        -o -name ".xlDownload" -o -name ".thumbnails" \) -type d -exec rm -rf {} + 2>/dev/null || true
    find "$m" -type d -empty -delete 2>/dev/null || true
done

# --- Trim old backups (as in the original Speed-Up module) -------------------
# Keeps only the 3 most recent call/SMS/MIUI backup sets.
# Set CLYRA_TRIM_BACKUPS=0 to keep all backups.
if [ "${CLYRA_TRIM_BACKUPS:-1}" = "1" ]; then
    ls -dt /data/media/0/SwiftBackup/accounts/*/backups/calls/local/* 2>/dev/null | tail -n +4 | xargs -r rm -rf
    ls -dt /data/media/0/SwiftBackup/accounts/*/backups/sms/local/* 2>/dev/null | tail -n +4 | xargs -r rm -rf
    ls -dt /data/media/0/MIUI/backup/AllBackup/*/ 2>/dev/null | tail -n +4 | xargs -r rm -rf
    log "Trimmed old backups (kept 3 most recent)"
else
    log "Backup trimming skipped (CLYRA_TRIM_BACKUPS=0)"
fi

log "Cleanup complete"
