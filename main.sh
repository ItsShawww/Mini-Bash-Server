#!/usr/bin/env bash

get_cpu_name() {
    local name=""

    if command -v lscpu >/dev/null 2>&1; then
        name=$(lscpu 2>/dev/null | awk -F': ' '/Model name:/ {print $2; exit}')
    fi

    if [[ -z "$name" && -r /proc/cpuinfo ]]; then
        name=$(awk -F': ' '/model name|Hardware/ {print $2; exit}' /proc/cpuinfo)
    fi

    echo "${name:-Unavailable}"
}

get_ram() {
    if command -v free >/dev/null 2>&1; then
        free -h 2>/dev/null | awk '/Mem:/ {print $2; found=1} END {if (!found) print "Unavailable"}'
    else
        echo "Unavailable"
    fi
}

get_ram_usage() {
    if command -v free >/dev/null 2>&1; then
        free -m 2>/dev/null | awk '/Mem:/ {print $3 "MB/" $2 "MB"; found=1} END {if (!found) print "Unavailable"}'
    else
        echo "Unavailable"
    fi
}

get_cpu_usage() {
    if command -v top >/dev/null 2>&1; then
        local usage
        usage=$(top -bn1 2>/dev/null | awk '/Cpu\(s\)/ {
            for (i=1; i<=NF; i++) {
                if ($i ~ /^id,?$/) {
                    idle=$(i-1)
                    gsub(/,/, "", idle)
                    printf "%.1f%%", 100-idle
                    found=1
                }
            }
            if (found) exit
        }')

        echo "${usage:-Unavailable}"
    else
        echo "Unavailable"
    fi
}

get_gpu_name() {
    if command -v lspci >/dev/null 2>&1; then
        local gpu
        gpu=$(lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -n1 | sed -E 's/^[^:]*: //; s/ \(rev.*//')

        echo "${gpu:-Unavailable (GPU not exposed)}"
    else
        echo "Unavailable (lspci missing)"
    fi
}

get_gpu_usage() {
    local gpu_file

    for gpu_file in /sys/class/drm/card*/device/gpu_busy_percent; do
        if [[ -r "$gpu_file" ]]; then
            cat "$gpu_file" 2>/dev/null | awk '{print $1 "%"}'
            return
        fi
    done

    echo "Unavailable"
}

while true; do

    CPU_NAME=$(get_cpu_name)
    RAM_TOTAL=$(get_ram)
    GPU_NAME=$(get_gpu_name)

    CPU_USAGE=$(get_cpu_usage)
    GPU_USAGE=$(get_gpu_usage)
    RAM_USAGE=$(get_ram_usage)

    PAGE="<html>
    <head>
        <title>Homelab Monitor++</title>
    </head>

    <style>
        body {
            margin: 0;
            min-height: 100vh;
            display: flex;
            justify-content: center;
            flex-direction: column;
            align-items: center;
            background: #EBEBD8;
            color: #9BA685;
            font-family: sans-serif;
        }

        .dashboard {
            width: 85%;
        }

        .specs, .currstat {
            text-align: left;
            padding: 30px;
            border: 1px solid #455230;
            border-radius: 15px;
            background: #637545;
            margin: 1vw;
        }

        .title {
            width: 100%;
            box-sizing: border-box;
            text-align: center;
            padding: 30px;
            border: 1px solid #455230;
            border-radius: 15px;
            background: #637545;
            margin: 1vw 0;
        }

        .container {
            display: flex;
            width: 100%;
            justify-content: center;
            align-items: stretch;
        }

        .specs {
            flex: 1;
        }

        .currstat {
            flex: 0 0 auto;
        }

        .about {
            text-align: center;
            padding: 20px;
        }
    </style>

    <body>
        <div class='dashboard'>
            <div class='title'>
                <h1><u>HOMELAB MONITOR++</u></h1>
                <h3>Timestamp: $(date)</h3>
            </div>

            <div class='container'>
                <div class='specs'>
                    <h1><u>SPECS:</u></h1>
                    <h3>CPU name: $CPU_NAME</h3>
                    <h3>Available RAM: $RAM_TOTAL</h3>
                    <h3>GPU: $GPU_NAME</h3>
                </div>

                <div class='currstat'>
                    <h1><u>STATS:</u></h1>
                    <h3>CPU usage: $CPU_USAGE</h3>
                    <h3>GPU usage: $GPU_USAGE</h3>
                    <h3>RAM usage: $RAM_USAGE</h3>
                </div>
            </div>

            <div class='about'>
                <h3>
                    This is my first ever Bash project!
                    It took me a while to get around with Bash,
                    but it was really fun. GG!
                </h3>
            </div>
        </div>
    </body>
    </html>"

    REQUEST=$(printf 'HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nConnection: close\r\n\r\n%s' "$PAGE" |
        nc -l -p 8080 -q 1)

    echo "Received Request: $REQUEST"

    {
        echo "===== SYSTEM LOG ====="
        echo "Timestamp: $(date)"
        echo "CPU: $CPU_USAGE"
        echo "RAM: $RAM_USAGE"
        echo "GPU: $GPU_USAGE"
        echo "======================"
        echo
    } >> system.log

done

