#!/usr/bin/env bash

while true; do
    PAGE="<html>
    <head><title>Homelab Monitor++</title></head>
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

        .specs {
            text-align: left;
            padding: 30px;
            border: 1px solid #455230;
            border-radius: 15px;
            background: #637545;
            margin: 1vw;
        }
        
        .currstat {
            text-align: left;
            padding: 30px;
            border: 1px solid #455230;
            border-radius: 15px;
            background: #637545;
            margin: 1vw;
        }

        .dashboard {
            width: 85%;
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
        
    </style>
    <body>
        <div class="dashboard">
            <div class="title">
                <h1><u>HOMELAB MONITOR++</u></h1>
                <h3>Timestamp: $(date)</h3>
            </div>
            <div class="container">
                <div class="specs">
                    <h1><u>SPECS:</u></h1>
                    <h3>CPU name: $(lscpu | grep "Model name:" | cut -d ':' -f 2 | xargs)</h3>
                    <h3>Available Ram: $(free -h | awk '/Mem:/ {print $2}')</h3>
                    <h3>GPU: $(lspci | grep -iE 'vga|3d|display' | sed -E 's/.*\[AMD\/ATI\] //; s/ \(rev.*//')</h3>
                </div>
                <div class="currstat">
                    <h1><u>STATS:</u></h1>
                    <h3>CPU usage: $(top -bn1 | awk '/Cpu\(s\)/ {print 100-$8 "%"}')</h3>
                    <h3>GPU usage: $(cat /sys/class/drm/card*/device/gpu_busy_percent)%</h3>
                    <h3>RAM usage: $(free -m | awk '/Mem:/ {print $3}')MB/$(free -m | awk '/Mem:/ {print $2}')MB</h3>
                </div>
            </div>
            <div class="about">
                <h3>This is my first ever Bash project it took me a while to get around with Bash as it's certainly not the most easiest language as it lacks many features a standard programming language has but anyway it was really fun to use it and now hopefully I've learnt enough to use it a bit more comfortable! GG!</h3>
            </div>
        </div>
    </body>
    </html>
    " 

    REQUEST=$(echo -e "HTTP/1.1 200 OK\n\n $PAGE" | nc -l -p 8080 -q 1)
    echo "Received Request: $REQUEST"
    {
        echo "===== SYSTEM LOG ====="
        echo "Timestamp: $(date)"
        echo "CPU: $(top -bn1 | awk '/Cpu\(s\)/ {print 100-$8 "%"}')"
        echo "RAM: $(free -h | awk '/Mem:/ {print $3 "/" $2}')"
        echo "GPU: $(cat /sys/class/drm/card*/device/gpu_busy_percent)%"
        echo "======================"
        echo
    } >> system.log
done
