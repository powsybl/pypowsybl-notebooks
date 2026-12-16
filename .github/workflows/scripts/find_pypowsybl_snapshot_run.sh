#!/usr/bin/env bash
set -uo pipefail

# Decide whether the notebooks can be tested against a pypowsybl Snapshot CI run.
#
# Usage: find_pypowsybl_snapshot_run.sh [run_id]
#
# Environment:
#   GH_TOKEN            token used by gh (required by gh)
#   GITHUB_OUTPUT       file receiving the outputs (default: stdout)
#   PYPOWSYBL_REPO      default powsybl/pypowsybl
#   PYPOWSYBL_WORKFLOW  default snapshot-ci.yml
#   MAX_AGE_HOURS       default 24 (ignored when run_id is given)
#
# Outputs: should_run (true|false), run_id, run_url, reason
#
# Exit code: 0 for both "run" and "skip" decisions, non-zero when the status
# of the pypowsybl run cannot be read.

PYPOWSYBL_REPO="${PYPOWSYBL_REPO:-powsybl/pypowsybl}"
PYPOWSYBL_WORKFLOW="${PYPOWSYBL_WORKFLOW:-snapshot-ci.yml}"
MAX_AGE_HOURS="${MAX_AGE_HOURS:-24}"
OUTPUT_FILE="${GITHUB_OUTPUT:-/dev/stdout}"
# Tolerated clock difference (seconds) between GitHub and the runner.
CLOCK_SKEW_SECONDS=300

die() {
  echo "ERROR: $*" >&2
  exit 1
}

# Replace line breaks so that a value cannot add a field to the output file.
one_line() {
  local value=$1
  value=${value//$'\r'/ }
  value=${value//$'\n'/ }
  printf '%s' "$value"
}

# Write the decision to the output file and stop. Every value is kept on one line.
decide() {
  local should_run run_id run_url reason
  should_run=$(one_line "$1")
  run_id=$(one_line "$2")
  run_url=$(one_line "$3")
  reason=$(one_line "$4")
  {
    echo "should_run=$should_run"
    echo "run_id=$run_id"
    echo "run_url=$run_url"
    echo "reason=$reason"
  } >>"$OUTPUT_FILE"
  if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    echo "should_run=$should_run run_id=$run_id reason=$reason"
  fi
  exit 0
}

# Return the pypowsybl run as a JSON object on stdout, or nothing when the workflow has no run on main.
fetch_run() {
  local run_id=${1:-}
  local response run
  if [[ -n "$run_id" ]]; then
    response=$(gh api "repos/$PYPOWSYBL_REPO/actions/runs/$run_id") ||
      die "cannot read run $run_id of $PYPOWSYBL_REPO"
    [[ -n "${response//[[:space:]]/}" ]] ||
      die "empty response when reading run $run_id of $PYPOWSYBL_REPO"
    run=$response
  else
    response=$(gh api "repos/$PYPOWSYBL_REPO/actions/workflows/$PYPOWSYBL_WORKFLOW/runs?branch=main&per_page=1") ||
      die "cannot list runs of $PYPOWSYBL_WORKFLOW on main of $PYPOWSYBL_REPO"
    [[ -n "${response//[[:space:]]/}" ]] ||
      die "empty response when listing runs of $PYPOWSYBL_WORKFLOW"
    # Only a well-formed empty list means "no run"; anything else is an error.
    run=$(jq -c '
      if (.workflow_runs | type) == "array"
      then (.workflow_runs[0] // empty)
      else error("workflow_runs is not an array")
      end' <<<"$response" 2>/dev/null) ||
      die "unexpected response when listing runs of $PYPOWSYBL_WORKFLOW: ${response:0:200}"
    if [[ -z "$run" ]]; then
      return 0
    fi
  fi
  if ! jq -e '
    type == "object"
    and (.id | type == "number" and . == floor)
    and (.status | type == "string")
    and (.conclusion | type == "null" or type == "string")
    and (.html_url | type == "string" and test("^https://"))' \
    >/dev/null 2>&1 <<<"$run"; then
    die "unexpected run payload from GitHub API: ${run:0:200}"
  fi
  printf '%s\n' "$run"
}

# Age in seconds of the run start, computed by jq so it does not depend on GNU or BSD date.
run_age_seconds() {
  jq -er '
    (.run_started_at // error("run_started_at is missing"))
    | sub("\\.[0-9]+Z$"; "Z")
    | fromdateiso8601
    | (now - .) | floor' <<<"$1"
}

main() {
  local requested_run_id=${1:-}

  if [[ -n "$requested_run_id" && ! "$requested_run_id" =~ ^[0-9]+$ ]]; then
    die "run_id must be numeric, got '$requested_run_id'"
  fi
  if [[ ! "$MAX_AGE_HOURS" =~ ^[0-9]+$ ]]; then
    die "MAX_AGE_HOURS must be a non-negative integer, got '$MAX_AGE_HOURS'"
  fi

  local run
  run=$(fetch_run "$requested_run_id") || exit 1
  if [[ -z "$run" ]]; then
    if [[ -n "$requested_run_id" ]]; then
      die "no data for run $requested_run_id"
    fi
    decide false "" "" "No $PYPOWSYBL_WORKFLOW run found on main of $PYPOWSYBL_REPO."
  fi

  local run_id run_url status conclusion
  run_id=$(jq -r '.id' <<<"$run")
  run_url=$(jq -r '.html_url' <<<"$run")
  status=$(jq -r '.status' <<<"$run")
  conclusion=$(jq -r '.conclusion // ""' <<<"$run")

  if [[ -n "$requested_run_id" ]]; then
    if [[ "$conclusion" != "success" ]]; then
      decide false "$run_id" "$run_url" \
        "Requested pypowsybl run $run_id is not green (status: $status, conclusion: ${conclusion:-none})."
    fi
    decide true "$run_id" "$run_url" \
      "Using requested pypowsybl run $run_id (conclusion: success)."
  fi

  if [[ "$status" != "completed" ]]; then
    decide false "$run_id" "$run_url" \
      "Latest pypowsybl $PYPOWSYBL_WORKFLOW run on main is not completed (status: $status)."
  fi
  if [[ "$conclusion" != "success" ]]; then
    decide false "$run_id" "$run_url" \
      "Latest pypowsybl $PYPOWSYBL_WORKFLOW run on main is not green (conclusion: ${conclusion:-none})."
  fi

  local age max_age
  age=$(run_age_seconds "$run") || die "cannot compute the age of pypowsybl run $run_id"
  if ((age < -CLOCK_SKEW_SECONDS)); then
    die "pypowsybl run $run_id starts in the future ($((-age)) s ahead of this runner)"
  fi
  if ((age < 0)); then
    age=0
  fi
  max_age=$((MAX_AGE_HOURS * 3600))
  if ((age >= max_age)); then
    decide false "$run_id" "$run_url" \
      "Latest green pypowsybl run $run_id is stale: started $((age / 3600)) h ago, limit is $MAX_AGE_HOURS h."
  fi

  decide true "$run_id" "$run_url" \
    "Latest pypowsybl run $run_id is green and started $((age / 3600)) h ago."
}

main "$@"
