#!/bin/bash -e

# Install and configure Claude Code plugins

DIR=$(cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd)
KNOWN_MARKETPLACES=$HOME/.claude/plugins/known_marketplaces.json

# Third-party marketplaces, as name:github-repo
# Official marketplace (claude-plugins-official) is built in and auto-updated
MARKETPLACES=(
    ponytail:DietrichGebert/ponytail
)

# Plugins, as plugin@marketplace
PLUGINS=(
    # Keep Claude from overbuilding code
    ponytail@ponytail
    # Up to date library documentation lookup
    context7@claude-plugins-official
    # Security warnings and review on Claude generated code
    security-guidance@claude-plugins-official
    # Audit and keep CLAUDE.md files up to date
    claude-md-management@claude-plugins-official
    # Create hooks to prevent unwanted behaviors
    hookify@claude-plugins-official
)

# Install Claude Code if not present
if ! command -v claude > /dev/null; then
    $DIR/install-claude-code.sh
    export PATH="$HOME/.local/bin:$PATH"
fi

# Install Node.js, required by plugin hooks like ponytail ones
if ! command -v node > /dev/null; then
    $DIR/install-nodejs.sh
fi

# Add third-party marketplaces, or refresh them if already added
for marketplace in "${MARKETPLACES[@]}"; do
    name=${marketplace%%:*}
    repo=${marketplace#*:}
    if claude plugin marketplace list | grep -q "$repo"; then
        claude plugin marketplace update "$name"
    else
        claude plugin marketplace add "$repo"
    fi

    # Enable auto-update, disabled by default for third-party marketplaces,
    # so their plugins are updated in the background by Claude Code
    node -e '
    const fs = require("fs");
    const [file, name] = process.argv.slice(1);
    const marketplaces = JSON.parse(fs.readFileSync(file, "utf8"));
    marketplaces[name].autoUpdate = true;
    fs.writeFileSync(file, JSON.stringify(marketplaces, null, 2) + "\n");
    ' "$KNOWN_MARKETPLACES" "$name"
done

# Install plugins for the user, or update them if already installed
installed=$(claude plugin list)
for plugin in "${PLUGINS[@]}"; do
    if grep -q "$plugin" <<< "$installed"; then
        claude plugin update "$plugin"
    else
        claude plugin install --scope user "$plugin"
    fi
done

# Hide ponytail band above the prompt, same as running /ponytail band off
echo off > $HOME/.claude/.ponytail-band
