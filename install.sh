#!/bin/bash
#
# Sets up a Mac for development. Safe to run more than once.
#
# The packages are listed in Brewfile. Each person can list their own in
# Brewfile.local, which git ignores.
#
# When adding something, add it to one of those files. Install it here only if
# Homebrew doesn't have it or its version can't work here. In that case, use the
# official method and say why in a comment. Don't pin versions, so that a new
# machine always gets the latest.
#
# Each step is a function. main, at the bottom, runs them in order. Ask with
# confirm before changing a setting, starting something or removing something.

# Stop if any step fails.
set -e

# Ask a yes or no question. Anything but yes means no, and so does having nobody
# there to answer.
confirm() {
  local answer=""
  read -r -p "$1 [y/N] " answer || echo
  case "$answer" in
    [Yy] | [Yy][Ee][Ss]) return 0 ;;
    *) return 1 ;;
  esac
}

# Install Homebrew on a new machine (macOS asks for your password)
install_homebrew() {
  if [ ! -x /opt/homebrew/bin/brew ]; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi

  # Make Homebrew available while this script runs.
  eval "$(/opt/homebrew/bin/brew shellenv)"

  # Leave anything already installed as it is, instead of upgrading it.
  export HOMEBREW_NO_INSTALL_UPGRADE=1
  export HOMEBREW_BUNDLE_NO_UPGRADE=1

  # Stop Homebrew removing things by itself. The clean_up functions ask first.
  export HOMEBREW_NO_INSTALL_CLEANUP=1
  export HOMEBREW_NO_AUTOREMOVE=1
}

# Set brewfiles to the shared list, then your own if you have one.
find_brewfiles() {
  brewfiles=(Brewfile)
  if [ -f Brewfile.local ]; then
    brewfiles+=(Brewfile.local)
  fi
}

# Install everything in the Brewfiles (macOS asks for your password)
install_packages() {
  local file
  for file in "${brewfiles[@]}"; do
    brew bundle install --file="$file"
  done
}

# In the terminal, use Homebrew's tools before the older ones Apple includes.
add_homebrew_to_terminal() {
  if grep -q "brew shellenv" ~/.zshrc 2>/dev/null; then
    return
  fi
  if confirm "Use Homebrew's tools first in the terminal, including for python? This edits ~/.zshrc."; then
    cat >> ~/.zshrc <<'EOF'

# Use Homebrew's tools first, including for python and python3.
eval "$(/opt/homebrew/bin/brew shellenv)"
export PATH="/opt/homebrew/opt/python/libexec/bin:$PATH"
EOF
  fi
}

# Socket Firewall blocks malicious JavaScript and Python packages.
# Homebrew doesn't have it. It keeps itself up to date.
#
# Don't add mvn or gradle here. The free version doesn't check Java packages, and
# Java ignores its proxy, but it still prints "Protected by Socket Firewall".
#
# To run a tool without it once: command uv
set_up_socket_firewall() {
  local tool tools=()

  # Leave out any that are already set up, and any alias of your own.
  for tool in pnpm pip pip3 uv uvx; do
    if ! grep -q "^alias $tool=" ~/.zshrc 2>/dev/null; then
      tools+=("$tool")
    fi
  done

  if [ ${#tools[@]} -gt 0 ] &&
    confirm "Use Socket Firewall to block malicious packages? This installs it if needed and edits ~/.zshrc to run these through it: ${tools[*]}. It doesn't support private package registries."; then
    npm install -g sfw
    {
      echo
      echo "# Block malicious packages with Socket Firewall."
      for tool in "${tools[@]}"; do
        echo "alias $tool=\"sfw $tool\""
      done
    } >> ~/.zshrc
  elif grep -q '^alias [a-z0-9]*="sfw ' ~/.zshrc 2>/dev/null; then
    # Already in use, so only make sure it's installed.
    npm install -g sfw
  fi
}

# Check for the lines that block_npm_in_terminal adds.
npm_is_blocked() {
  grep -q '^np[mx]() { echo .np[mx] is blocked\.' ~/.zshrc 2>/dev/null
}

# Offer to block npm, or to unblock it if it's already blocked.
choose_npm_block() {
  if npm_is_blocked; then
    if confirm "npm and npx are blocked in the terminal. Unblock them? This edits ~/.zshrc."; then
      unblock_npm_in_terminal
    fi
  else
    block_npm_in_terminal
  fi
}

# To run the real npm once: command npm
# To unblock it: ./install.sh unblock-npm
block_npm_in_terminal() {
  # Leave your own npm function as it is.
  if grep -q '^npm() {' ~/.zshrc 2>/dev/null; then
    return
  fi
  if confirm "Block npm and npx in the terminal, so that you use pnpm instead? This edits ~/.zshrc."; then
    cat >> ~/.zshrc <<'EOF'

# Block npm and npx.
npm() { echo 'npm is blocked. Use pnpm, or "command npm" to run it anyway.' >&2; return 1; }
npx() { echo 'npx is blocked. Use pnpm dlx, or "command npx" to run it anyway.' >&2; return 1; }
EOF
  fi
}

# Undo block_npm_in_terminal. This removes only the lines that this script added,
# so your own npm function stays.
unblock_npm_in_terminal() {
  local updated

  if ! npm_is_blocked; then
    echo "This script isn't blocking npm, so there is nothing to change."
    return
  fi

  # Hold back each blank line, so that the one above the block goes with it. An
  # earlier version put the pnpm alias in the same block, so keep that.
  updated="$(LC_ALL=C awk '
    /^np[mx]\(\) { echo .np[mx] is blocked\./ { next }
    $0 == "# Block npm and npx." { blank = 0; next }
    $0 == "# Block npm and npx, and run pnpm through Socket Firewall." {
      $0 = "# Run pnpm through Socket Firewall."
    }
    blank { print ""; blank = 0 }
    $0 == "" { blank = 1; next }
    { print }
    END { if (blank) print "" }
  ' ~/.zshrc)"

  # Write into the existing file, to keep its permissions and any symlink.
  printf '%s\n' "$updated" > ~/.zshrc
  echo "Unblocked npm and npx. Open a new terminal window to use them."
}

# Docker looks for its plugins in ~/.docker/cli-plugins, but Homebrew puts them
# elsewhere. Link them, instead of editing ~/.docker/config.json, because Colima
# writes to that file too.
set_up_docker_plugins() {
  local source=/opt/homebrew/lib/docker/cli-plugins
  local plugin plugins=()

  # Docker already looks in Homebrew's folder.
  if grep -qF "$source" ~/.docker/config.json 2>/dev/null; then
    return
  fi

  # Leave any that are already there, such as Docker Desktop's.
  for plugin in docker-buildx docker-compose; do
    if [ ! -e ~/.docker/cli-plugins/"$plugin" ] && [ ! -L ~/.docker/cli-plugins/"$plugin" ]; then
      plugins+=("$plugin")
    fi
  done
  if [ ${#plugins[@]} -eq 0 ]; then
    return
  fi

  if confirm "Let the docker command find these plugins: ${plugins[*]}? This adds links to them in ~/.docker/cli-plugins."; then
    mkdir -p ~/.docker/cli-plugins
    for plugin in "${plugins[@]}"; do
      ln -s "$source/$plugin" ~/.docker/cli-plugins/"$plugin"
    done
  fi
}

# Containers, using only Colima. It runs Linux VMs: an everyday one with Docker
# inside, and a separate one with containerd for AI agents.
#
# After a restart, start the VMs again with "colima start" and "colima start ai".

# Print what the everyday VM runs, such as docker or containerd, even if it's
# stopped. Print nothing if there is no VM.
everyday_vm_runtime() {
  colima list 2>/dev/null | awk '$1 == "default" { print $7 }'
}

# Everyday VM. It can read and change your whole home folder.
start_everyday_vm() {
  local runtime
  runtime="$(everyday_vm_runtime)"

  # An earlier version of this script used containerd, which the docker command
  # can't use. Colima can't convert a VM, so it has to be deleted.
  if [ -n "$runtime" ] && [ "$runtime" != docker ]; then
    echo "Your everyday virtual machine uses $runtime, so the docker command can't use it."
    if confirm "Replace it with a new one that uses Docker? This permanently deletes its containers, images, volumes and settings. The new one can read and change your whole home folder."; then
      colima delete --data --force
      colima start --runtime docker
      return
    fi
  fi

  if colima status >/dev/null 2>&1; then
    return
  fi
  if confirm "Start a virtual machine for containers? It can read and change your whole home folder."; then
    colima start --runtime "${runtime:-docker}"
  fi
}

# Sandbox VM for AI agents. The only folder it shares with the Mac is
# ~/ai-sandbox. Run agents inside it: colima ssh -p ai
start_ai_vm() {
  if colima status -p ai >/dev/null 2>&1; then
    return
  fi
  if confirm "Start a separate virtual machine for AI agents? The only Mac folder it can use is ~/ai-sandbox."; then
    mkdir -p "$HOME/ai-sandbox"
    colima start ai --runtime containerd --mount "$HOME/ai-sandbox:w"
  fi
}

# Set old_pythons to the Homebrew Pythons that can go, and uv_pythons to the ones
# that uv downloaded.
find_old_pythons() {
  local keep file listed formula

  # Each new Python (such as 3.16) installs next to the last one, so find all but
  # the latest and any listed in a Brewfile.
  keep="$(basename "$(brew --prefix python)")"
  for file in "${brewfiles[@]}"; do
    listed="$(brew bundle list --formula --file="$file")"
    keep="$keep"$'\n'"$listed"
  done

  old_pythons=()
  for formula in $(brew list --formula | grep '^python@3' || true); do
    if ! grep -qxF "$formula" <<< "$keep"; then
      old_pythons+=("$formula")
    fi
  done

  # Homebrew's Python is used instead of these. If a project needs another
  # version, uv downloads it again.
  uv_pythons="$(uv python list --only-installed --managed-python)"
}

list_old_pythons() {
  echo "These Python versions can be removed:"
  if [ ${#old_pythons[@]} -gt 0 ]; then
    printf '  %s (Homebrew)\n' "${old_pythons[@]}"
  fi
  if [ -n "$uv_pythons" ]; then
    echo "$uv_pythons" | awk '{ print "  " $1 " (uv)" }'
  fi
}

remove_old_pythons() {
  local formula
  if [ ${#old_pythons[@]} -gt 0 ]; then
    for formula in "${old_pythons[@]}"; do
      # Homebrew refuses if another tool still needs it.
      brew uninstall "$formula" || echo "Kept $formula."
    done
  fi
  if [ -n "$uv_pythons" ]; then
    uv python uninstall --all
  fi
}

# Remove older Pythons, so that there is only one copy.
clean_up_pythons() {
  kept_pythons=no
  find_old_pythons
  if [ ${#old_pythons[@]} -eq 0 ] && [ -z "$uv_pythons" ]; then
    return
  fi

  list_old_pythons
  if confirm "Remove them?"; then
    remove_old_pythons
  else
    kept_pythons=yes
  fi
}

clean_up_homebrew() {
  local unused

  if confirm "Remove old versions and downloads that Homebrew no longer needs?"; then
    brew cleanup
  fi

  # Don't offer this if you kept the Pythons, because it could remove them.
  if [ "$kept_pythons" = yes ]; then
    return
  fi
  unused="$(brew autoremove --dry-run)"
  if [ -n "$unused" ]; then
    echo "$unused"
    if confirm "Remove these packages, which nothing needs any more?"; then
      brew autoremove
    fi
  fi
}

main() {
  # Find the Brewfiles wherever this script is run from.
  cd "$(dirname "$0")"

  install_homebrew
  find_brewfiles
  install_packages
  add_homebrew_to_terminal
  set_up_socket_firewall
  choose_npm_block
  set_up_docker_plugins
  start_everyday_vm
  start_ai_vm
  clean_up_pythons
  clean_up_homebrew

  echo "Done."
}

case "${1:-}" in
  "") main ;;
  unblock-npm) unblock_npm_in_terminal ;;
  *)
    echo "Usage: ./install.sh              Set up this Mac" >&2
    echo "       ./install.sh unblock-npm  Allow npm and npx in the terminal again" >&2
    exit 1
    ;;
esac
