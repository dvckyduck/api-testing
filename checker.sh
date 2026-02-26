#!/bin/bash

GREEN='\033[0;32m'
RED='\033[0;31m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m' 

echo -e "${CYAN}====================================================${NC}"
echo -e "${CYAN}    ULTIMATE TERMINAL USERNAME CHECKER (V5)         ${NC}"
echo -e "${CYAN}====================================================${NC}"

read -p "API Endpoint URL[default: http://127.0.0.1]: " URL </dev/tty
URL=${URL:-http://127.0.0.1}

read -p "Save available usernames to [default: available.txt]: " OUT_FILE </dev/tty
OUT_FILE=${OUT_FILE:-available.txt}

read -p "Delay between requests in sec (e.g., 0, 0.5)[default: 0.5]: " DELAY </dev/tty
DELAY=${DELAY:-0.5}

read -p "Path to proxy list file (e.g., proxies.txt)[Leave blank for none]: " PROXY_FILE </dev/tty

PROXIES=()
PROXY_INDEX=0

if [[ -n "$PROXY_FILE" ]]; then
    if [[ -f "$PROXY_FILE" ]]; then
        while IFS= read -r line || [[ -n "$line" ]]; do
            clean_proxy=$(echo "$line" | tr -d '\r' | xargs)
            if [[ -n "$clean_proxy" ]]; then
                PROXIES+=("$clean_proxy")
            fi
        done < "$PROXY_FILE"
        
        if [[ ${#PROXIES[@]} -gt 0 ]]; then
            echo -e "${GREEN}[+] Loaded ${#PROXIES[@]} proxies from $PROXY_FILE${NC}"
        else
            echo -e "${RED}[!] Proxy file is empty. Running direct connection.${NC}"
        fi
    else
        echo -e "${RED}[!] File '$PROXY_FILE' not found! Running direct connection.${NC}"
    fi
fi

check_api() {
    local user=$1
    local payload="{\"username\":\"$user\"}"
    local proxy_args=()
    local current_proxy="NONE (Direct)"
    
    if [[ ${#PROXIES[@]} -gt 0 ]]; then
        current_proxy="${PROXIES[$PROXY_INDEX]}"
        proxy_args=("-x" "$current_proxy")
        PROXY_INDEX=$(( (PROXY_INDEX + 1) % ${#PROXIES[@]} ))
    fi

    echo -e "${YELLOW}----------------------------------------------------${NC}"
    echo -e "[-] Testing Username : ${CYAN}${user}${NC}"
    echo -e "[-] Using Proxy      : ${YELLOW}${current_proxy}${NC}"
    
    local response=$(curl -m 10 -s "${proxy_args[@]}" -X POST "$URL" \
        -H "Content-Type: application/json" \
        -d "$payload")

    if [[ -z "$response" ]]; then
        echo -e "[-] Server Response  : ${RED}[Connection Failed / Timeout]${NC}"
    else
        echo -e "[-] Server Response  : ${YELLOW}${response}${NC}"
    fi

    if echo "$response" | grep -q '"taken": *false'; then
        echo -e "${GREEN}[+] VERDICT          : AVAILABLE! (Saved to $OUT_FILE)${NC}"
        echo "$user" >> "$OUT_FILE"
    elif echo "$response" | grep -q '"taken": *true'; then
        echo -e "${RED}[!] VERDICT          : TAKEN${NC}"
    else
        echo -e "${RED}[?] VERDICT          : ERROR OR BAD PROXY${NC}"
    fi
    
    sleep "$DELAY" 
}

echo ""
echo "Choose Generation Method:"
echo "1) Random Letters (e.g., abcd)"
echo "2) Random Alphanumeric (e.g., a1b2)"
echo "3) Sequential Numbers (e.g., user1, user2)"
echo "4) Custom Wordlist (.txt file)"
read -p "Choice[1-4]: " OPTION </dev/tty

INFINITE_MSG="${CYAN}[!] Running in INFINITE mode. Press Ctrl+C to stop.${NC}"

case $OPTION in
    1)
        read -p "Length of username (e.g., 4): " len </dev/tty
        read -p "How many to check? (Enter 0 for INFINITE): " count </dev/tty
        [[ "$count" -eq 0 ]] && echo -e "$INFINITE_MSG"
        
        i=1
        while true; do
            if [[ "$count" -ne 0 ]] && [[ "$i" -gt "$count" ]]; then break; fi
            user=$(cat /dev/urandom | tr -dc 'a-z' | fold -w $len | head -n 1)
            check_api "$user"
            ((i++))
        done
        ;;
    2)
        read -p "Length of username (e.g., 4): " len </dev/tty
        read -p "How many to check? (Enter 0 for INFINITE): " count </dev/tty
        [[ "$count" -eq 0 ]] && echo -e "$INFINITE_MSG"

        i=1
        while true; do
            if [[ "$count" -ne 0 ]] && [[ "$i" -gt "$count" ]]; then break; fi
            user=$(cat /dev/urandom | tr -dc 'a-z0-9' | fold -w $len | head -n 1)
            check_api "$user"
            ((i++))
        done
        ;;
    3)
        read -p "Prefix word (e.g., test): " prefix </dev/tty
        read -p "Start number (e.g., 1): " start_num </dev/tty
        read -p "End number (Enter 0 for INFINITE): " end_num </dev/tty
        [[ "$end_num" -eq 0 ]] && echo -e "$INFINITE_MSG"

        i=$start_num
        while true; do
            if [[ "$end_num" -ne 0 ]] && [[ "$i" -gt "$end_num" ]]; then break; fi
            user="${prefix}${i}"
            check_api "$user"
            ((i++))
        done
        ;;
    4)
        read -p "Path to your wordlist (e.g., names.txt): " wordlist </dev/tty
        if [[ -f "$wordlist" ]]; then
            while IFS= read -r user; do
                user=$(echo "$user" | tr -d '\r')
                [[ -z "$user" ]] && continue
                check_api "$user"
            done < "$wordlist"
        else
            echo -e "${RED}[!] Error: File '$wordlist' not found.${NC}"
        fi
        ;;
    *)
        echo "Invalid choice. Exiting."
        exit 1
        ;;
esac

echo -e "\n${GREEN}Finished! All available usernames are saved in $OUT_FILE.${NC}"
