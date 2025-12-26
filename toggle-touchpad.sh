#!/bin/bash
# 触摸板控制脚本
# 用法: touchpad.sh [enable|disable|toggle]

# 触摸板设备ID
TOUCHPAD_MOUSE_ID=13
TOUCHPAD_ID=14

# 获取当前触摸板状态
get_touchpad_state() {
    xinput list-props $TOUCHPAD_ID | grep "Device Enabled" | awk '{print $4}'
}

# 启用触摸板
enable_touchpad() {
    xinput enable $TOUCHPAD_MOUSE_ID
    xinput enable $TOUCHPAD_ID
    echo "触摸板已启用"
}

# 禁用触摸板
disable_touchpad() {
    xinput disable $TOUCHPAD_MOUSE_ID
    xinput disable $TOUCHPAD_ID
    echo "触摸板已禁用"
}

# 切换触摸板状态
toggle_touchpad() {
    TOUCHPAD_STATE=$(get_touchpad_state)
    if [ "$TOUCHPAD_STATE" = "1" ]; then
        disable_touchpad
    else
        enable_touchpad
    fi
}

# 主逻辑
case "${1:-toggle}" in
    enable)
        enable_touchpad
        ;;
    disable)
        disable_touchpad
        ;;
    toggle)
        toggle_touchpad
        ;;
    *)
        echo "用法: $0 [enable|disable|toggle]"
        echo "  enable  - 启用触摸板"
        echo "  disable - 禁用触摸板"
        echo "  toggle  - 切换触摸板状态（默认）"
        exit 1
        ;;
esac
