#!/usr/bin/env bash
# Cada 2 s imprime:  temp_cpu uso_cpu% temp_gpu uso_gpu% ram_usada_MB ram_total_MB
#
# nvidia-smi se lanza una sola vez en modo bucle (-l 2) y marca el ritmo: antes se
# arrancaba un nvidia-smi nuevo cada 2 s (~35 ms de CPU por llamada, todo el día).
hw=""
for h in /sys/class/hwmon/hwmon*; do
    [[ $(cat "$h/name" 2>/dev/null) == coretemp || $(cat "$h/name" 2>/dev/null) == k10temp ]] && hw=$h
done

read_cpu() { read -r _ u n s i w q sq _ < /proc/stat; idle=$((i + w)); total=$((u + n + s + i + w + q + sq)); }
read_cpu; p_idle=$idle; p_total=$total

emit() {   # $1 = "temp_gpu uso_gpu"
    t=0; [[ -n $hw ]] && t=$(( $(cat "$hw/temp1_input") / 1000 ))
    read_cpu
    dt=$((total - p_total)); di=$((idle - p_idle)); use=0
    ((dt > 0)) && use=$(( 100 * (dt - di) / dt ))
    p_idle=$idle; p_total=$total
    mem=$(awk '/^MemTotal:/ {t=$2} /^MemAvailable:/ {a=$2} END {printf "%d %d", (t-a)/1024, t/1024}' /proc/meminfo)
    echo "$t $use $1 $mem"
}

if command -v nvidia-smi >/dev/null; then
    exec {nv}< <(exec nvidia-smi --query-gpu=temperature.gpu,utilization.gpu --format=csv,noheader,nounits -l 2 2>/dev/null)
    nvpid=$!
    trap 'kill "$nvpid" 2>/dev/null; exit' EXIT INT TERM HUP   # que no quede nvidia-smi suelto al cerrar el shell
    # en modo bucle la temperatura viene con decimales (34.56): nos quedamos con la parte entera
    while IFS=', ' read -r gt gu _ <&"$nv"; do gt=${gt%.*}; emit "${gt:-0} ${gu:-0}"; done
fi
# sin NVIDIA (o si nvidia-smi se cae, p. ej. al actualizar el driver): sin datos de GPU
while true; do sleep 2; emit "0 0"; done
