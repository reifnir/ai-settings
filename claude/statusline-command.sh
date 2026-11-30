#!/usr/bin/env bash
# Claude Code status line: context window + 5h/7d rate limit usage

input=$(cat)

total_input=$(echo "$input" | jq -r '.context_window.total_input_tokens // 0')
total_output=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0')
window_size=$(echo "$input" | jq -r '.context_window.context_window_size // 0')
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')

five_h=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
seven_d=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')

fmt_num() {
  if   [ "$1" -ge 1000000 ]; then printf "%.1fM" "$(echo "$1/1000000" | bc -l)"
  elif [ "$1" -ge 1000 ];    then printf "%.0fk" "$(echo "$1/1000"    | bc -l)"
  else                            printf "%d" "$1"
  fi
}

color_for_pct() {
  local p=$1
  if   [ "$p" -ge 80 ]; then printf "\033[0;31m"
  elif [ "$p" -ge 60 ]; then printf "\033[0;33m"
  else                       printf "\033[0;32m"
  fi
}
reset="\033[0m"

# --- Context window segment ---
if [ -n "$used_pct" ] && [ "$window_size" -gt 0 ]; then
  pct_int=$(printf "%.0f" "$used_pct")
  filled=$(( pct_int / 10 ))
  [ "$filled" -gt 10 ] && filled=10
  empty=$(( 10 - filled ))
  bar=""
  for i in $(seq 1 $filled); do bar="${bar}#"; done
  for i in $(seq 1 $empty);  do bar="${bar}-"; done
  total_used=$((total_input + total_output))
  color=$(color_for_pct "$pct_int")
  ctx_seg=$(printf "ctx ${color}[${bar}]${reset} $(fmt_num $total_used)/$(fmt_num $window_size) (${pct_int}%%)")
else
  ctx_seg="ctx: no data"
fi

# --- 5h rate limit segment ---
if [ -n "$five_h" ]; then
  five_int=$(printf "%.0f" "$five_h")
  color=$(color_for_pct "$five_int")
  five_seg=$(printf "5h ${color}${five_int}%%${reset}")
else
  five_seg="5h --"
fi

# --- 7d rate limit segment ---
if [ -n "$seven_d" ]; then
  seven_int=$(printf "%.0f" "$seven_d")
  color=$(color_for_pct "$seven_int")
  seven_seg=$(printf "7d ${color}${seven_int}%%${reset}")
else
  seven_seg="7d --"
fi

printf "%b  |  %b  |  %b" "$ctx_seg" "$five_seg" "$seven_seg"
