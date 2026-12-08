# Resolve a live terminal's project from the recognized foreground agent.
# herdr-core preserves the terminal's launch cwd across shell reuse.
hc_project_cwd() {
	local hc="$1" terminal="$2" address cwd info foreground_cwd
	address=$(jq -r '.address // empty' <<<"$terminal")
	cwd=$(jq -r '.cwd // empty' <<<"$terminal")
	if [[ "$address" =~ ^t[[:alnum:]]+$ ]] &&
		info=$("$hc" get --json "$address" 2>/dev/null) &&
		foreground_cwd=$(jq -er --argjson terminal "$terminal" '
			def provider:
				if IN("claude", "claude-code") then "claude"
				elif IN("antigravity", "agy") then "agy"
				elif IN("gemini", "gemini-cli") then "gemini"
				elif IN("codex", "grok") then .
				else null end;
			($terminal.agent | provider) as $agent |
			select($agent != null and .address == $terminal.address and .state == "live") |
			.foreground | select((.name | provider) == $agent) |
			.cwd | strings | select(startswith("/"))' <<<"$info" 2>/dev/null); then
		cwd=$foreground_cwd
	fi
	[[ "$cwd" = /* ]] && (cd -- "$cwd" && pwd -P)
}
