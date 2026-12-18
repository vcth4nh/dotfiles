#!/bin/sh
# Put the state first so it stays visible in tmux's 21-column pane title.
if ! command -v jq >/dev/null 2>&1; then
    printf 'agy | %s\n' "${PWD##*/}"
    exit 0
fi

exec jq -r '
    (if .tool_confirmation_pending then "approval" else .agent_state // "idle" end) as $state
    | {
        initializing: "🚀", authenticating: "🔑", idle: "😴", working: "🏃",
        thinking: "🤔", tool_use: "🛠️", reviewing: "🔎", approval: "✋", error: "❌"
      } as $icons
    | ([.workspace.current_dir, .cwd, env.PWD] | map(select(. != null and . != "")) | first) as $dir
    | ($dir | split("/") | map(select(length > 0)) | last // "/") as $folder
    | "\($icons[$state] // "🤖") \($state) | \($folder)"
    | gsub("[[:cntrl:]]"; " ")
'
