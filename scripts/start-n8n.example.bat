@echo off
REM Copy this file to start-n8n.bat and fill in your tunnel URL.
REM Do not commit the filled-in copy.
set GENERIC_TIMEZONE=Asia/Kolkata
set TZ=Asia/Kolkata
set NODE_FUNCTION_ALLOW_BUILTIN=crypto
set N8N_PROXY_HOPS=1
set WEBHOOK_URL=https://YOUR-TUNNEL-URL/
n8n
