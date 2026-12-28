#!/bin/sh
# Runs inside a Linux VM, through Run Command. Reads only, and never prints a token.
# Arguments: identity type, identity value, region, workspace ID. Use "none" for anything unknown.
id_type="$1"; id_value="$2"; region="$3"; workspace="$4"

echo "service=$(systemctl is-active azuremonitoragent 2>/dev/null || true)"

# Ask the VM's local identity endpoint for a token, the way the agent does. Keep only the status code.
url="http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https%3A%2F%2Fmonitor.azure.com%2F"
case "$id_type" in
  mi_res_id) url="$url&msi_res_id=$id_value" ;;
  client_id | object_id) url="$url&$id_type=$id_value" ;;
esac
echo "token=$(curl -s -m 10 --noproxy '*' -o /dev/null -w '%{http_code}' -H Metadata:true "$url")"

# Any HTTP answer, even an error, proves the connection works. Only a failed connection counts as blocked.
reach() { if curl -s -m 10 -o /dev/null "https://$1/"; then echo open; else echo blocked; fi; }
echo "control=$(reach "$region.handler.control.monitor.azure.com")"
if [ "$workspace" = none ]; then echo "ingest=unknown"; else echo "ingest=$(reach "$workspace.ods.opinsights.azure.com")"; fi

# Each file here is a rule the agent has downloaded.
echo "rules=$(find /etc/opt/microsoft/azuremonitoragent/config-cache/configchunks -type f 2>/dev/null | wc -l | tr -d ' ')"
