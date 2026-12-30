#!/bin/bash
set -euo pipefail

test_root="$(cd "$(dirname "$0")" && pwd)"
readonly test_root
run_dir="$(mktemp -d /private/tmp/cocaine-test.XXXXXX)"
readonly run_dir
readonly source_script="$test_root/../cocaine"
readonly test_script="$run_dir/cocaine"

cleanup() {
  /bin/rm -R "$run_dir"
}
trap cleanup EXIT

sed \
  -e "s|/usr/bin/pmset|$test_root/bin/pmset|g" \
  -e "s|/usr/bin/sudo|$test_root/bin/sudo|g" \
  -e "s|/usr/bin/caffeinate|$test_root/bin/caffeinate|g" \
  -e "s|/private/tmp/cocaine.lock|$run_dir/lock|g" \
  -e 's|/bin/sleep 1|/bin/sleep 0.01|' \
  "$source_script" >"$test_script"
chmod +x "$test_script" "$test_root/bin/"*

export COCAINE_TEST_STATE="$run_dir/state"
export COCAINE_TEST_ARGS="$run_dir/args"
printf '0' >"$COCAINE_TEST_STATE"

"$test_script" -d -t 12
[[ "$(<"$COCAINE_TEST_STATE")" == "0" ]]
[[ "$(<"$COCAINE_TEST_ARGS")" == $'-d\n-t\n12' ]]

export COCAINE_TEST_STATUS=7
set +e
"$test_script" -i
status=$?
set -e
[[ "$status" == "7" ]]
[[ "$(<"$COCAINE_TEST_STATE")" == "0" ]]

export COCAINE_TEST_SUDO_STATUS=1
set +e
"$test_script" -i
status=$?
set -e
[[ "$status" == "1" ]]
[[ ! -e "$run_dir/lock" ]]
unset COCAINE_TEST_SUDO_STATUS

unset COCAINE_TEST_STATUS
printf '1' >"$COCAINE_TEST_STATE"
"$test_script" -s 2>/dev/null
[[ "$(<"$COCAINE_TEST_STATE")" == "1" ]]

set +e
printf 'n\n' | "$test_script" --doctor >/dev/null
status=$?
set -e
[[ "$status" == "1" ]]
[[ "$(<"$COCAINE_TEST_STATE")" == "1" ]]

printf 'y\n' | "$test_script" --doctor >/dev/null
[[ "$(<"$COCAINE_TEST_STATE")" == "0" ]]

/bin/mkdir "$run_dir/lock"
printf '999999\n' >"$run_dir/lock/pid"
: >"$run_dir/lock/keep"
set +e
output="$("$test_script" -i 2>&1)"
status=$?
set -e
[[ "$status" == "75" && "$output" == *"--doctor"* ]]
printf 'y\n' | "$test_script" --doctor >/dev/null
[[ ! -e "$run_dir/lock" ]]

/bin/mkdir "$run_dir/lock"
printf '%s\n' "$$" >"$run_dir/lock/pid"
printf '1' >"$COCAINE_TEST_STATE"
"$test_script" --doctor >/dev/null
[[ -e "$run_dir/lock" ]]
/bin/rm -f "$run_dir/lock/pid"
/bin/rmdir "$run_dir/lock"

printf '0' >"$COCAINE_TEST_STATE"
export COCAINE_TEST_DELAY=0.3
"$test_script" -i &
first_pid=$!
while [[ "$(<"$COCAINE_TEST_STATE")" != "1" ]]; do
  /bin/sleep 0.01
done
set +e
"$test_script" -i 2>/dev/null
status=$?
set -e
[[ "$status" == "75" ]]
wait "$first_pid"
[[ "$(<"$COCAINE_TEST_STATE")" == "0" ]]

# Killed outright: the root guard must still restore normal sleep.
"$test_script" -i &
first_pid=$!
while [[ ! -e "$run_dir/lock/ready" ]]; do
  /bin/sleep 0.01
done
/bin/kill -9 "$first_pid"
wait "$first_pid" 2>/dev/null || true
for _ in {1..200}; do
  [[ -e "$run_dir/lock" ]] || break
  /bin/sleep 0.01
done
[[ ! -e "$run_dir/lock" ]]
[[ "$(<"$COCAINE_TEST_STATE")" == "0" ]]

"$test_script" --help | /usr/bin/grep -q '^Usage: cocaine'
"$test_script" --version | /usr/bin/grep -Eq '^cocaine [0-9]+\.[0-9]+\.[0-9]+$'

echo "cocaine tests passed"
