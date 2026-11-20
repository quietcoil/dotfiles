#!/usr/bin/env bash
# Cada 2 s imprime:  temp_cpu uso_cpu% temp_gpu uso_gpu% ram_usada_MB ram_total_MB
hw=""
for h in /sys/class/hwmon/hwmon*; do
    [[ $(cat "$h/name" 2>/dev/null) == coretemp || $(cat "$h/name" 2>/dev/null) == k10temp ]] && hw=$h
done

read_cpu() { read -r _ u n s i w q sq _ < /proc/stat; idle=$((i + w)); total=$((u + n + s + i + w + q + sq)); }
read_cpu; p_idle=$idle; p_total=$total

while true; do
    sleep 2
    t=0; [[ -n $hw ]] && t=$(( $(cat "$hw/temp1_input") / 1000 ))
    read_cpu
    dt=$((total - p_total)); di=$((idle - p_idle)); use=0
    ((dt > 0)) && use=$(( 100 * (dt - di) / dt ))
    p_idle=$idle; p_total=$total
    gpu=$(nvidia-smi --query-gpu=temperature.gpu,utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d ' ' | tr ',' ' ')
    mem=$(awk '/^MemTotal:/ {t=$2} /^MemAvailable:/ {a=$2} END {printf "%d %d", (t-a)/1024, t/1024}' /proc/meminfo)
    echo "$t $use ${gpu:-0 0} $mem"
done
