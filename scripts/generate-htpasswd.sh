#!/bin/sh
user=${METRIC_USER:-metrics}
pass=${METRIC_PASS:-password123}
htpasswd -bc ./htpasswd $user "$pass"
echo "Wrote ./htpasswd with user: $user"

