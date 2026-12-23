# Mac setup

`install.sh` sets up a Mac for development. The repo is public and other people run it on their own Macs.

## Ask before changing someone's Mac

Running the script is consent to install Homebrew and what the Brewfiles list, and nothing more. Before it does any of these, ask with `confirm`:

- Changes a setting, such as a line in `~/.zshrc`
- Starts something, such as a virtual machine
- Removes something

For each question:

- Say what will happen in plain words, including anything risky.
- Treat no as the default. Pressing Return, or having nobody there to answer, changes nothing.
- Ask about one decision at a time.
- Don't ask if it's already done or there is nothing to do. The exception is offering to undo a setting that could get in someone's way, such as the npm block.
- After a no, carry on with the next step.

If the script changes a setting that could get in someone's way, give them an easy way to undo it, such as `./install.sh unblock-npm`. Remove only what the script added. A command that someone types to do one thing needs no extra question.

Tools can also change things on their own, as Homebrew does when it cleans up. Turn that off, so that no answer is bypassed.

## Structure

- Packages go in `Brewfile`, not in `install.sh`. Don't pin versions.
- `Brewfile.local` holds a person's own packages. Never commit it or copy its contents into other files.
- Each step in `install.sh` is a function, and `main` runs them in order. The script must be safe to run more than once.
- The script runs in the Bash 3.2 that macOS includes, with `set -e`.
- When the script's behaviour changes, update `README.md` too.

## Testing

Check syntax with `/bin/bash -n install.sh`. Don't run `install.sh` to test it, because it changes the Mac. Use stand-ins for `brew`, `uv`, `npm` and `colima`, and a temporary `HOME`. Test yes, no and no input.
