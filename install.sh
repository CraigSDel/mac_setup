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

# Stop if any step fails.
set -e

# Find the Brewfiles wherever this script is run from.
cd "$(dirname "$0")"

# Install Homebrew on a new machine (macOS asks for your password)
if [ ! -x /opt/homebrew/bin/brew ]; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Make Homebrew available while this script runs.
eval "$(/opt/homebrew/bin/brew shellenv)"

# Leave anything already installed as it is, instead of upgrading it.
export HOMEBREW_NO_INSTALL_UPGRADE=1
export HOMEBREW_BUNDLE_NO_UPGRADE=1

# Install the shared packages, then your own (macOS asks for your password)
brewfiles=(Brewfile)
if [ -f Brewfile.local ]; then
  brewfiles+=(Brewfile.local)
fi
for file in "${brewfiles[@]}"; do
  brew bundle install --file="$file"
done

# In the terminal, use Homebrew's tools before the older ones Apple includes.
if ! grep -q "brew shellenv" ~/.zshrc 2>/dev/null; then
  cat >> ~/.zshrc <<'EOF'

# Use Homebrew's tools first, including for python and python3.
eval "$(/opt/homebrew/bin/brew shellenv)"
export PATH="/opt/homebrew/opt/python/libexec/bin:$PATH"
EOF
fi

# Socket Firewall blocks malicious packages: sfw pnpm install
# Homebrew doesn't have it. It keeps itself up to date.
npm install -g sfw

# In the terminal, run pnpm through Socket Firewall and block npm and npx.
# To run the real npm anyway: command npm
if ! grep -q "# Block npm" ~/.zshrc 2>/dev/null; then
  cat >> ~/.zshrc <<'EOF'

# Block npm and npx, and run pnpm through Socket Firewall.
alias pnpm="sfw pnpm"
npm() { echo "npm is blocked. Use pnpm." >&2; return 1; }
npx() { echo "npx is blocked. Use pnpm dlx." >&2; return 1; }
EOF
fi

# Homebrew can list a Java version as installed even if its installer was
# interrupted, so reinstall any whose files are missing.
for version in 25 21; do
  if [ ! -d "/Library/Java/JavaVirtualMachines/temurin-$version.jdk" ]; then
    brew reinstall --cask --force "temurin@$version"
  fi
done

# Containers, using only Colima. It runs a Linux VM with containerd inside, and
# its nerdctl command takes the place of the docker command.

# Everyday VM. It can read and change your whole home folder.
colima start --runtime containerd

# Add the nerdctl command (macOS may ask for your password)
if [ ! -x /usr/local/bin/nerdctl ]; then
  colima nerdctl install
fi

# Sandbox VM for AI agents. The only folder it shares with the Mac is
# ~/ai-sandbox. Run agents inside it: colima ssh -p ai
mkdir -p "$HOME/ai-sandbox"
colima start ai --runtime containerd --mount "$HOME/ai-sandbox:w"

# After a restart, start the VMs again with "colima start" and "colima start ai".

# Remove older versions, so that there is only one copy of each tool. Java 25 and
# 21 are both kept on purpose.

# Each new Python (such as 3.16) installs next to the last one, so remove all but
# the latest and any listed in a Brewfile. Homebrew refuses if another tool still
# needs the older one.
keep_pythons="$(basename "$(brew --prefix python)")"
for file in "${brewfiles[@]}"; do
  listed="$(brew bundle list --formula --file="$file")"
  keep_pythons="$keep_pythons"$'\n'"$listed"
done
for formula in $(brew list --formula | grep '^python@3' || true); do
  if ! grep -qxF "$formula" <<< "$keep_pythons"; then
    brew uninstall "$formula" || echo "Kept $formula."
  fi
done

# Remove Pythons that uv downloaded, and use Homebrew's instead. If a project
# needs another version, uv downloads it again.
uv python uninstall --all

# Remove dependencies nothing needs any more, then old versions and downloads.
brew autoremove
brew cleanup

echo "Done."
