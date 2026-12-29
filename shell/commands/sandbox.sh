if command -v bwrap >/dev/null 2>&1; then
	sandbox() {
		local extra=()
		if [[ "${1:-}" == -* ]]; then
			while [[ $# -gt 0 && "$1" != -- ]]; do
				extra+=("$1")
				shift
			done
			if [[ "${1:-}" != -- ]]; then
				echo "sandbox: extra bwrap flags must end with --" >&2
				return 1
			fi
			shift
		fi

    # Check to enable SIGWINCH for resizing
    local session=(--new-session)
    if [[ "$(cat /proc/sys/dev/tty/legacy_tiocsti 2>/dev/null)" == 0 ]]; then
    	session=()
    fi

		bwrap \
			--unshare-all --share-net --die-with-parent "${session[@]}" --clearenv \
			--ro-bind /nix /nix \
			--ro-bind /run/current-system /run/current-system \
			--ro-bind /bin /bin \
			--ro-bind /usr /usr \
			--ro-bind-try /etc/ssl /etc/ssl \
			--ro-bind-try /etc/static /etc/static \
			--ro-bind-try /etc/resolv.conf /etc/resolv.conf \
			--proc /proc --dev /dev --tmpfs /tmp --tmpfs "$HOME" \
			--bind "$PWD" "$PWD" --chdir "$PWD" \
			"${extra[@]}" \
			--setenv HOME "$HOME" \
			--setenv PATH /run/current-system/sw/bin \
			--setenv TERM "$TERM" \
			--setenv COLORTERM "${COLORTERM:-}" \
			--setenv LANG "${LANG:-C.UTF-8}" \
			"${@:-/run/current-system/sw/bin/bash}" # drop into a bash shell if no command provided
	}
fi
