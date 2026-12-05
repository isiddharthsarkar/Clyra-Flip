#!/system/bin/sh
# Clyra-Flip 6.6.192 - Early display initialization
# Forces framebuffer init before bootlogo to prevent bootloop over Mi logo

LOG=/dev/kmsg
echo "[Clyra-Flip] Starting early display init..." > $LOG

# Enable fbdev emulation for msm_drm
echo 1 > /sys/module/drm_kms_helper/parameters/fbdev_emulation 2>/dev/null

# Force early framebuffer console
echo 1 > /sys/module/msm_drm/parameters/fbdev_con 2>/dev/null

# Enable all available framebuffers
for fb in /sys/class/graphics/fb*; do
    if [ -d "$fb" ]; then
        echo 1 > "$fb"/blank 2>/dev/null
        echo 0 > "$fb"/blank 2>/dev/null
    fi
done

# Trigger earlycon output for debug
echo "[Clyra-Flip] Early display init complete" > $LOG

exit 0
