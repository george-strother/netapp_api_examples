#!/bin/bash -x 
# https://docs.netapp.com/us-en/active-iq-unified-manager/health-checker/concept_how_scripts_work_with_alerts.html
# Format: 
# ARGV[0] = "-eventID" 
# ARGV[1] = eventID # The Value 
# ARGV[2] = "-eventName"
# ARGV[3] = eventName # The Value
# ARGV[4] = "-eventSeverity"
# ARGV[5] = eventSeverity # The Value
# ARGV[6] = "-eventSourceID"
# ARGV[7] = eventSourceID # The Value
# ARGV[8] = "-eventSourceName"
# ARGV[9] = eventSourceName # The Value
# ARGV[10] = "-eventSourceType"
# ARGV[11] = eventSourceType # The Value
# ARGV[12] = "-eventState"
# ARGV[13] = eventState # The Value
# ARGV[14] = "-eventArgs"
# ARGV[15] = eventArgs # The Value

## PAGERDUTY WEBHOOK EXAMPLE - https://support.pagerduty.com/main/docs/pd-cef
# {
#   "payload": {
#     "summary": "Example alert on host1.example.com",
#     "timestamp": "2015-07-17T08:42:58.315+0000",
#     "source": "monitoringtool:cloudvendor:central-region-dc-01:852559987:cluster/api-stats-prod-003",
#     "severity": "info",
#     "component": "postgres",
#     "group": "prod-datapipe",
#     "class": "deploy",
#     "custom_details": {
#       "ping time": "1500ms",
#       "load avg": 0.75
#     }
#   } ...
# }

EVENT_ID=${2}  # id number of the message vol.offline 
EVENT_NAME=${4}  # Message Type e.g. vol.offline
EVENT_SEVERITY=${6}  # Err or Alert or information
EVENT_SOURCE_ID=${8}  # AIQUM ID # of Aggr or Volume etc
EVENT_SOURCE_NAME=${10}  # Aggr or Volume Name e.g. aggr1 or vol12345
EVENT_SOURCE_TYPE=${12}  # AGGR or VOLUME or LIF etc
EVENT_STATE=${14}  # new or expired 
EVENT_ARGS=${16}  # Extra args from ems

WEBHOOK_URL="http://rhel1:8000"
TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")
HOSTNAME=$(hostname)
URI="https://$HOSTNAME/alerts/$EVENT_ID"
PAGERDUTY_ROUTING_KEY="1234-abcd-5678-efgh" 
JSON_BODY=$(cat <<EOF
{
  "payload": {
    "summary": "[$EVENT_NAME] on [$EVENT_SOURCE_TYPE] : [$EVENT_SOURCE_NAME]",
    "timestamp": "$TIMESTAMP",
    "source": "$URI",
    "severity": "$EVENT_SEVERITY",
    "component": "$EVENT_SOURCE_TYPE",
    "group": "netapp-alerts",
    "class": "$EVENT_NAME",
    "custom_details": {
      "args": "$EVENT_ARGS",
      "state": "$EVENT_STATE"
    }
  },
  "routing_key": "${PAGERDUTY_ROUTING_KEY}",
  "event_action": "trigger"
}
EOF
)

curl -X POST -H 'Content-Type: application/json' --data "$JSON_BODY" $WEBHOOK_URL
