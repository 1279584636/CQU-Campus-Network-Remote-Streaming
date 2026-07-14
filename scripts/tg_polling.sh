#!/bin/sh

TG_BOT_TOKEN="你的_BOT_TOKEN"
ALLOWED_CHAT_ID="你的_CHAT_ID"
OFFSET_FILE="/tmp/tg_bot_offset"

if [ -f "$OFFSET_FILE" ]; then
    OFFSET=$(cat "$OFFSET_FILE")
else
    OFFSET=0
fi

while true; do
    RESPONSE=$(curl -s --max-time 45 "https://api.telegram.org/bot${TG_BOT_TOKEN}/getUpdates?offset=${OFFSET}&timeout=30")

    if [ -z "$RESPONSE" ] || ! echo "$RESPONSE" | grep -q '"ok":true'; then
        sleep 5
        continue
    fi

    UPDATE_ID=$(echo "$RESPONSE" | jsonfilter -e '@.result[0].update_id')

    if [ -n "$UPDATE_ID" ]; then
        CHAT_ID=$(echo "$RESPONSE" | jsonfilter -e '@.result[0].message.chat.id')
        TEXT=$(echo "$RESPONSE" | jsonfilter -e '@.result[0].message.text')

        if [ "$CHAT_ID" = "$ALLOWED_CHAT_ID" ]; then
            if [ "$TEXT" = "/ip" ] || [ "$TEXT" = "ip" ]; then
                CURRENT_IP=$(ubus call network.interface.wan status | jsonfilter -e '@["ipv4-address"][0].address')
                if [ -z "$CURRENT_IP" ]; then
                    CURRENT_IP="未获取到校园网 IP"
                fi
                MESSAGE="🌐 宿舍路由器当前内网 IP：%0A$CURRENT_IP"
                curl -s -X POST "https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage" \
                    -d "chat_id=${ALLOWED_CHAT_ID}" \
                    -d "text=${MESSAGE}" > /dev/null
            fi
        fi

        OFFSET=$((UPDATE_ID + 1))
        echo "$OFFSET" > "$OFFSET_FILE"
    fi

    sleep 1
done
