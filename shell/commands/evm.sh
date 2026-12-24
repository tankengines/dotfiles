_create_tunnel() {
	local sock="$HOME/.ssh/anvil-tunnel.sock"

	# Tunnel already up
	ssh -S "$sock" -O check anvil.local >/dev/null 2>&1 && return 0

	# Remove any stale socket left by a crashed tunnel
	rm -f "$sock"

	ssh -fN -M -S "$sock" \
		-o ExitOnForwardFailure=yes \
		-o ServerAliveInterval=30 -o ServerAliveCountMax=3 \
		-R 11434:localhost:11434 anvil.local ||
		echo "etsn: could not start the Ollama tunnel, continuing without it" >&2
}

evm() {
	_create_tunnel

	if [[ "$PWD" == "$HOME"/proj/* ]]; then
		local proj="${PWD#"$HOME"/proj/}"
		proj="${proj%%/*}"
		ssh -t anvil.local "cd /mnt/proj/$(printf %q "$proj") 2>/dev/null; exec \$SHELL -l"
	else
		ssh anvil.local
	fi
}
