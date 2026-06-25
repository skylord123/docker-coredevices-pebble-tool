#!/bin/bash
# Set up the pebble SDK environment for the current user.
# pebble-tool 5.x stores the SDK under ~/.local/share/pebble-sdk (XDG).

PEBBLE_SDK_ROOT="/home/pebble/.local/share/pebble-sdk"

if [ -n "$HOME" ]; then
    mkdir -p "$HOME/.local/share"
    if [ ! -e "$HOME/.local/share/pebble-sdk" ]; then
        ln -sf "$PEBBLE_SDK_ROOT" "$HOME/.local/share/pebble-sdk"
    fi
    # Legacy path used by some tooling and older docs
    if [ ! -e "$HOME/.pebble-sdk" ]; then
        ln -sf "$PEBBLE_SDK_ROOT" "$HOME/.pebble-sdk"
    fi
fi

# Ensure the toolchain is in PATH
export PATH="$PEBBLE_SDK_ROOT/SDKs/current/toolchain/arm-none-eabi/bin:$PATH"

exec "$@"
