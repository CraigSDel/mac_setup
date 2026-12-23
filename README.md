# Mac setup

One script that sets up a new Mac for development: command-line tools, Java, apps and containers. It installs almost everything with [Homebrew](https://brew.sh), at the latest version.

The shared packages are listed in [Brewfile](Brewfile), and you can [add your own](#add-your-own-packages). [Read the script](install.sh) before running it, as it also changes some settings.

## Before you run it

You need an Apple silicon Mac and an administrator account.

On a Mac you already use, note that the script:

- **Removes Python versions.** It uninstalls every Python that uv downloaded, and older Homebrew Pythons, unless another tool needs them or you list them in a Brewfile.
- **Cleans up Homebrew.** It runs `brew autoremove` and `brew cleanup`, which remove unused dependencies, old versions and old downloads.
- **Blocks `npm` and `npx` in the terminal.** It adds lines to `~/.zshrc` so that you use pnpm instead.
- **Starts two virtual machines.** The everyday one can read and change your whole home folder.

## Run it

```sh
git clone https://github.com/CraigSDel/mac_setup.git
cd mac_setup
./install.sh
```

If macOS offers to install the Command Line Tools when you run `git`, accept, then run the commands again.

macOS asks for your password along the way. When the script prints `Done.`, open a new terminal window to pick up the changes to `~/.zshrc`.

If a step fails, the script stops. Fix the problem and run it again: it is safe to run more than once, and it doesn't upgrade tools you already have. To upgrade those, run `brew upgrade`.

## Add your own packages

Create a file called `Brewfile.local` next to `install.sh` and list what you want:

```ruby
# Command-line tools
brew "jq"

# Apps
cask "spotify"
```

Then run `./install.sh` again. To find a package's name, use `brew search`, for example `brew search spotify`.

Git ignores `Brewfile.local`, so your list stays on your Mac and updates to this project don't affect it. Back it up yourself if you want to use it on another Mac.

Taking a package out of the list doesn't uninstall it. Use `brew uninstall` for that.

To change what everyone gets, edit [Brewfile](Brewfile) instead. Both files use Homebrew's [Brewfile format](https://docs.brew.sh/Brew-Bundle-and-Brewfile).

## What it installs

| Group | Installed |
| --- | --- |
| Tools | git, GitHub CLI, Maven, Gradle, uv, Ruff, Node.js, pnpm, Python |
| Package security | [Socket Firewall](https://github.com/SocketDev/sfw-free) (`sfw`), installed with npm |
| Java | Temurin 25 and 21 |
| Apps | Visual Studio Code, Ghostty, Claude, Google Chrome |
| Containers | [Colima](https://github.com/abiosoft/colima) with containerd, and the `nerdctl` command |

## Using it

### JavaScript packages

In the terminal, `pnpm` runs through Socket Firewall, which blocks malicious packages. Use `pnpm dlx` in place of `npx`. To run the real npm anyway, use `command npm`.

These are shell shortcuts for interactive terminals. Scripts and other programs still run npm and pnpm directly.

### Containers

Use `nerdctl` in place of `docker`:

```sh
nerdctl run --rm hello-world
```

There are two virtual machines:

| Name | Purpose | Mac folders it can change |
| --- | --- | --- |
| `default` | Everyday work | Your home folder |
| `ai` | Running AI agents apart from your files | Only `~/ai-sandbox` |

To open a shell in the `ai` machine:

```sh
colima ssh -p ai
```

After restarting your Mac, start them again:

```sh
colima start
colima start ai
```
