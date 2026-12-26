# Mac setup

One script that sets up a new Mac for development: command-line tools, Java, apps and containers. It installs almost everything with [Homebrew](https://brew.sh), at the latest version.

The shared packages are listed in [Brewfile](Brewfile), and you can [add your own](#add-your-own-packages). [The script](install.sh) asks before it changes settings, starts anything or removes anything.

## Before you run it

You need an Apple silicon Mac and an administrator account.

The script installs Homebrew and the listed packages, then asks before it does anything else. Press Return to say no. It asks whether to:

- **Use Homebrew's tools first in the terminal**, ahead of the older ones Apple includes. This edits `~/.zshrc`.
- **Run pnpm, pip and uv through Socket Firewall**, which blocks malicious packages. This installs it and edits `~/.zshrc`. It doesn't support private package registries.
- **Block `npm` and `npx` in the terminal**, so that you use pnpm instead. If they're already blocked, it asks whether to unblock them. This edits `~/.zshrc`.
- **Let Docker find Compose and Buildx.** This adds links to them in `~/.docker/cli-plugins`.
- **Replace an everyday virtual machine that doesn't use Docker.** It only asks this if you have one, for example from an earlier version of this script. Saying yes permanently deletes that machine's containers, images, volumes and settings.
- **Start a virtual machine for containers.** It can read and change your whole home folder.
- **Start a separate virtual machine for AI agents.** The only Mac folder it can use is `~/ai-sandbox`.
- **Remove older Python versions.** It lists them first: every Python that uv downloaded, and older Homebrew Pythons that aren't in a Brewfile.
- **Clean up Homebrew**, by removing old versions, old downloads and packages nothing needs.

It skips a question if the step is already done or there is nothing to do. To change a no to a yes, run the script again.

## Run it

```sh
git clone https://github.com/CraigSDel/mac_setup.git
cd mac_setup
./install.sh
```

If macOS offers to install the Command Line Tools when you run `git`, accept, then run the commands again.

macOS asks for your password along the way. When the script prints `Done.`, open a new terminal window to pick up the changes to `~/.zshrc`.

If a step fails, the script stops. Fix the problem and run it again: it is safe to run more than once, and it doesn't upgrade tools you already have. To upgrade those, run `brew upgrade`.

If the Java installer is interrupted, Homebrew can list Java as installed when it isn't. To fix that, reinstall the version you need:

```sh
brew reinstall --cask --force temurin@25
```

### Commands

| Command | What it does |
| --- | --- |
| `./install.sh` | Sets up the Mac. Run it again at any time to install new packages or change an answer. |
| `./install.sh unblock-npm` | Unblocks `npm` and `npx` in the terminal, and does nothing else. |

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
| Package security | [Socket Firewall](https://github.com/SocketDev/sfw-free) (`sfw`), installed with npm if you say yes |
| Java | Temurin 25 and 21 |
| Apps | Visual Studio Code, Ghostty, Claude, Google Chrome |
| Containers | [Colima](https://github.com/abiosoft/colima), and the `docker` command with Compose and Buildx |

## Using it

These sections apply if you said yes to the matching questions.

### Socket Firewall

In the terminal, `pnpm`, `pip`, `pip3`, `uv` and `uvx` run through Socket Firewall, which blocks packages confirmed as malicious. Use them as usual.

- **To run one without it once,** put `command` in front, for example `command uv sync`. You need this for packages from a private registry.
- **To stop using it for a tool,** delete that tool's `alias` line from `~/.zshrc`, then open a new terminal window.

`python -m pip` doesn't go through it, so use `pip` instead.

**Java isn't protected.** The free version of Socket Firewall doesn't check Maven or Gradle packages. If you run `sfw mvn` or `sfw gradle`, it prints "Protected by Socket Firewall", but Java downloads the packages directly. Checking them needs [Socket Firewall Enterprise](https://docs.socket.dev/docs/socket-firewall-overview), which is paid.

Socket Firewall [collects anonymous usage data](https://docs.socket.dev/docs/socket-firewall-free#telemetry), including package names and your GitHub organization's name.

### npm

Use `pnpm` in place of `npm`, and `pnpm dlx` in place of `npx`.

If you blocked npm and need it:

- **To use it once,** put `command` in front, for example `command npm install`.
- **To unblock it,** run `./install.sh unblock-npm`, or run `./install.sh` and say yes when it offers to unblock npm. Then open a new terminal window.
- **To block it again,** run `./install.sh` and say yes when it offers to block npm.

These are shell shortcuts for interactive terminals. Scripts and other programs still run npm, pnpm, pip and uv directly.

### Containers

Use `docker` as usual. Colima runs it, so you don't need Docker Desktop:

```sh
docker run --rm hello-world
docker compose up
docker buildx build .
```

There are two virtual machines:

| Name | Purpose | Runs | Mac folders it can change |
| --- | --- | --- | --- |
| `default` | Everyday work | Docker | Your home folder |
| `ai` | Running AI agents apart from your files | containerd | Only `~/ai-sandbox` |

The `docker` command uses the `default` machine. For containers in the `ai` machine, use `nerdctl`, which takes the same kind of commands:

```sh
colima nerdctl --profile ai -- run --rm hello-world
```

If you kept an everyday machine that uses containerd, `docker` can't use it. Use `colima nerdctl -- run --rm hello-world` instead, or run `./install.sh` again to replace the machine.

To remove the links to Compose and Buildx:

```sh
rm ~/.docker/cli-plugins/docker-compose ~/.docker/cli-plugins/docker-buildx
```

To open a shell in the `ai` machine:

```sh
colima ssh -p ai
```

After restarting your Mac, start them again:

```sh
colima start
colima start ai
```
