#!/usr/bin/env bash
# push_cpu_freq.sh
# Collect average CPU frequency (Hz) and push to Pushgateway.
# Usage: ./push_cpu_freq.sh [pushgateway-url]
set -euo pipefail

PUSHGATEWAY="${1:-http://localhost:9091}"
JOB="cpu_freq_check"
INSTANCE="$(hostname -s || echo unknown)"

read_freq_from_proc() {
  if [ -r /proc/cpuinfo ]; then
    # extract all 'cpu MHz' values, average them
    mapfile -t mhz_vals < <(awk -F: '/cpu MHz/ { gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2 }' /proc/cpuinfo)
    if [ "${#mhz_vals[@]}" -gt 0 ]; then
      sum=0
      for v in "${mhz_vals[@]}"; do
        # convert to integer Hz
        # awk prints decimal, convert multiply by 1e6
        hz=$(awk -v m="$v" 'BEGIN { printf("%d", m * 1000000) }')
        sum=$((sum + hz))
      done
      avg=$((sum / ${#mhz_vals[@]}))
      echo "$avg"
      return 0
    fi
  fi
  return 1
}

source=""
if avg_hz="$(read_freq_from_proc 2>/dev/null || true)"; then
  source="proc"
else
  echo "ERROR: cannot read CPU frequency from /proc/cpuinfo" >&2
  exit 2
fi

# Log source for debugging
echo "Detected avg CPU freq: ${avg_hz} Hz (source: ${source})"

# Compose payload in Prometheus text format
payload=$(cat <<EOF
# HELP cpu_freq_hz_avg Average CPU frequency in Hz (pushed by push_cpu_freq.sh)
# TYPE cpu_freq_hz_avg gauge
cpu_freq_hz_avg{job="${JOB}",instance="${INSTANCE}"} ${avg_hz}
EOF
)

# Push to Pushgateway (replace the job/instance group)
curl -s --fail --data-binary @- "${PUSHGATEWAY}/metrics/job/${JOB}/instance/${INSTANCE}" <<< "${payload}" >/dev/null

echo "Pushed cpu_freq_hz_avg=${avg_hz} to ${PUSHGATEWAY}/metrics/job/${JOB}/instance/${INSTANCE}"