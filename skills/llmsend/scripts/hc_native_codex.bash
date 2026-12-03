# Select a private Codex app server without resuming or opening any thread.

codex_daemon_client() {
	local pid="$1" socket="$2"
	# Linux reports the two ends of each AF_UNIX connection as paired inodes.
	# Without a UUID in argv, require this live process to own a client end.
	command -v ss >/dev/null 2>&1 || return 1
	ss -Hxnp 2>/dev/null | awk -v pid="$pid" -v socket="$socket" '
		$2 != "ESTAB" {next}
		$5 == socket {peer[$8] = $6}
		index($0,"pid=" pid ",") {client[$6] = $8}
		END {for (id in client) if (peer[id] == client[id]) exit 0; exit 1}'
}

native_codex_target() {
	local info pid
	native_socket=$(realpath -e -- "${LLMSEND_CODEX_SOCKET:-${CODEX_HOME:-$HOME/.codex}/app-server-control/app-server-control.sock}" 2>/dev/null) || return 1
	[[ -S "$native_socket" ]] || return 1
	if [[ -z ${LLMSEND_WEBSOCAT:-} ]] && ! command -v websocat >/dev/null 2>&1; then
		local installed="${XDG_STATE_HOME:-$HOME/.local/state}/llmsend/native-websocket/bin/websocat"
		[[ -x "$installed" ]] || return 1
		export LLMSEND_WEBSOCAT="$installed"
	fi
	info=$("$HC" get --json "$address" 2>/dev/null) || return 1
	jq -e --arg cwd "$cwd" '
		.status.app == "codex" and (.status.state | IN("idle", "done")) and
		.foreground.cwd == $cwd and ((.foreground.argv // []) | index("--no-daemon") | not)' <<<"$info" >/dev/null || return 1
	native_thread=$(jq -r '[.foreground.argv as $a | range(1; $a|length) as $i |
		select($a[$i-1] | IN("resume", "--resume")) | $a[$i] |
		select(test("^[A-Fa-f0-9]{8}(-[A-Fa-f0-9]{4}){3}-[A-Fa-f0-9]{12}$"))] | first // empty' <<<"$info") || return 1
	if [[ -z "$native_thread" ]]; then
		pid=$(jq -er '.foreground.pid | select(type == "number" and . > 0)' <<<"$info") || return 1
		codex_daemon_client "$pid" "$native_socket" || return 1
	fi
}
