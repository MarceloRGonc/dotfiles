# dotfiles

My macOS setup, managed with [chezmoi](https://www.chezmoi.io/). It covers zsh
(Antidote, Powerlevel10k and a few plugins), git, the Ghostty terminal and the
Homebrew apps and tools I use.

There are no secrets in this repo. Your git name, email and GitHub username are
asked for the first time you run it, and tokens are read from Bitwarden when
needed.

The files chezmoi installs live in `home/`. A file called `dot_zshrc` ends up
as `~/.zshrc`, `dot_config/ghostty/config` as `~/.config/ghostty/config`, and
so on. Files ending in `.tmpl` are templates that chezmoi fills in.

## Setting up a new Mac

Install Homebrew, then chezmoi, then let chezmoi do the rest:

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew install chezmoi
chezmoi init --apply YOUR_GITHUB_USER/dotfiles
```

It asks for your git name, email and GitHub username, and which optional
package groups you want (see below). Then it copies the files into place and
installs the packages. Open a new terminal window when it finishes. The first
start is slower because the zsh plugins are downloaded, and Powerlevel10k may
print a one-time warning about it (see the end of this file).

If the repo is private, run `brew install gh && gh auth login` before the last
command.

## Trying it on a Mac that is already set up

Applying overwrites `~/.zshrc`, `~/.zprofile`, `~/.zsh_plugins.txt`,
`~/.zsh_plugins_late.txt`, `~/.p10k.zsh`, `~/.gitconfig` and the Ghostty config,
so keep a copy first:

```sh
for f in .zshrc .zprofile .zsh_plugins.txt .zsh_plugins_late.txt .p10k.zsh .gitconfig .config/ghostty/config; do
  [ -f ~/$f ] && cp ~/$f ~/$f.bak
done
```

Then clone the repo and look at what would change before applying it:

```sh
git clone https://github.com/YOUR_GITHUB_USER/dotfiles ~/dotfiles
chezmoi init --source ~/dotfiles
chezmoi diff
chezmoi apply
```

## Day to day

Edit a file with `chezmoi edit ~/.zshrc`. This opens the copy in the repo, and
`chezmoi apply` copies it to your home folder. If you changed the file in your
home folder directly, run `chezmoi add ~/.zshrc` to pull the change back into
the repo.

A few other commands you'll use:

- `chezmoi diff` shows what an apply would change.
- `chezmoi cd` opens a shell inside the repo, where you run the git commands.
- `chezmoi add <file>` starts tracking a new file.
- `chezmoi update` pulls changes made on another Mac and applies them.

## Choosing what gets installed

Packages are listed in `home/.chezmoidata/packages.yaml`, split into groups.
`core` goes on every Mac. The others are optional (developer tools, Java,
Node.js, Kubernetes, media, VPN and remote access, NTFS support, work apps),
and `chezmoi init` asks about each one on a new machine. Your answers are saved in
`~/.config/chezmoi/chezmoi.toml`.

To change the answers on a machine, either edit the `true`/`false` values in
that file or answer the questions again:

```sh
chezmoi init --prompt
chezmoi apply
```

To add a package, put it in the right group in `packages.yaml` and run
`chezmoi apply`. The install script reruns whenever the resulting list
changes. To force a rerun anyway:

```sh
chezmoi state delete-bucket --bucket=scriptState
chezmoi apply
```

Removing a package or turning a group off does not uninstall anything that is
already there. Use `brew uninstall` for that.

To add a whole new group, add it to `packages.yaml`, then add a question for
it in `home/.chezmoi.toml.tmpl` and an `if` line for it in
`home/.chezmoiscripts/run_onchange_before_brew-bundle.sh.tmpl`.

## Aliases and shell functions

The `.zshrc` loads every `*.zsh` file in `~/.config/zsh/`, in alphabetical
order. To add aliases or functions, drop a new file in that folder, for example
`~/.config/zsh/aliases.zsh`, and open a new terminal.

Whether a file is shared across Macs depends on where you create it:

- To share it, create it in the repo as `home/dot_config/zsh/<name>.zsh` (or
  run `chezmoi add ~/.config/zsh/<name>.zsh`) and commit it. Every Mac gets
  it on the next `chezmoi apply`.
- To keep it on one Mac only, create it in `~/.config/zsh/` and never add it to
  chezmoi. It is loaded but never ends up in the repo. A name like
  `work-aliases.zsh` makes that obvious.

chezmoi leaves untracked files in that folder alone, so a machine-specific file
survives `chezmoi apply`. Don't put secret values in either kind. Use `rbw`
(see below).

## Docker and Kubernetes

Docker runs on [Colima](https://github.com/abiosoft/colima) (part of the `dev`
group). The helpers live in `home/dot_config/zsh/general-alias.zsh`:

- `docker-start` starts Colima if it is not running. CPU, memory and disk can
  be overridden, for example `COLIMA_CPU=4 docker-start`.
- `docker-start --kubernetes` starts Colima with a local Kubernetes cluster
  (k3s). It only applies when Colima starts, so run `colima stop` first if it
  is already running.
- `docker-clean` removes unused containers, images, build cache and volumes. It
  asks for confirmation first and shows the disk usage before and after.
- `lazydocker` is a terminal UI to inspect containers, logs and volumes.

The `kubernetes` group installs `kubectl`, `k9s` (a terminal UI, like
lazydocker) and Helm. To check that the cluster works:

```sh
docker-start --kubernetes
kubectl config current-context   # should print "colima"
kubectl get nodes
k9s
```

If Colima runs out of disk space, check where it went with `docker system df -v`
and `colima list`. The disk can be increased but not shrunk:
`colima stop && COLIMA_DISK=100 docker-start`.

## Zsh plugins

Plugins are managed with [Antidote](https://antidote.sh/) and split into two
lists, because some of them have to load after zsh's completion system starts:

- `~/.zsh_plugins.txt` holds what loads before it: the Powerlevel10k theme and
  `zsh-completions`.
- `~/.zsh_plugins_late.txt` holds what loads after it: `fzf-tab`,
  `zsh-autosuggestions`, `zsh-history-substring-search` and
  `zsh-syntax-highlighting`. Keep `zsh-syntax-highlighting` last in this file.

To add a plugin, put its `user/repo` line in the right file in `home/`, run
`chezmoi apply` and open a new terminal. If a plugin does not show up,
delete the generated files so Antidote rebuilds them:

```sh
rm -f ~/.zsh_plugins.zsh ~/.zsh_plugins_late.zsh
exec zsh
```

Also set up in the `.zshrc`: `fzf` and `zoxide` (`z <part-of-a-folder-name>`
jumps to a folder you have visited before), and `fnm` when the `node` group is
on.

## Git

`~/.gitconfig` is generated from `home/dot_gitconfig.tmpl` and contains a set of
short aliases (`git s` for status, `git ck` for checkout, `git gl` for a log
graph, `git st` for the number of stashes, and so on). Read the file to see
them all. It also turns on `pull.rebase`, `push.autoSetupRemote`,
`fetch.prune` and a clearer conflict style.

The global ignore list is `home/dot_config/git/ignore`, installed to
`~/.config/git/ignore`. Git reads that path by itself, so nothing needs to be
configured. It only holds things that are never part of a project (OS files,
editor leftovers, compiled output, `.env` files). Archives such as `*.jar` and
`*.zip` are deliberately not in it, because a global rule would also hide files
projects need, like `gradle-wrapper.jar`.

To override it in one repo, add a `!pattern` line to that repo's `.gitignore`,
or add a file with `git add -f`.

## Keeping secrets out of git

Run this once after cloning the repo. It turns on the hooks in `.githooks/`,
which scan for secrets with [gitleaks](https://github.com/gitleaks/gitleaks)
(it is in the core package group):

```sh
git config core.hooksPath .githooks
```

After that, `git commit` is refused if the staged changes contain something
that looks like a token or key, and `git push` scans the whole history as a
second check. If a hook blocks you, remove the secret and try again. If it
was committed already, rewrite that commit and rotate the secret anyway.

Hooks only exist on your machine and can be skipped with `--no-verify`. If
the repo is public, GitHub's push protection also rejects pushes that contain
known token formats. You can check it under Settings, Code security.

## Using secrets from Bitwarden

The repo only stores the names of Bitwarden items, never their values. The
tool for this is [rbw](https://github.com/doy/rbw), which is in the core
package group. Set it up once:

```sh
rbw config set email YOUR_BITWARDEN_EMAIL
rbw config set pinentry pinentry-mac
rbw register   # bitwarden.com accounts only, asks for your API key
rbw login
```

Then `rbw get github-token` prints the password of the item with that name.
To use it without exporting the token everywhere, wrap it in a function in
`home/dot_config/zsh/secrets.zsh`:

```sh
ghx() { GH_TOKEN="$(rbw get github-token)" gh "$@"; }
```

Anything that only applies to one machine can go in `~/.zshrc.local`. The
`.zshrc` loads it, but chezmoi doesn't track it. Never commit `.env` files or
anything from `~/.ssh`, `~/.aws` or `~/.config/gh`.

## If something looks wrong

- Missing icons in the prompt: the terminal font needs to be JetBrainsMono
  Nerd Font. The Ghostty config already sets it.
- To redo the prompt, run `p10k configure` and then `chezmoi add ~/.p10k.zsh`.
- To change the git name, email or GitHub username, edit
  `~/.config/chezmoi/chezmoi.toml` and run `chezmoi apply`.
- Powerlevel10k warns about "console output during zsh initialization" the
  first time after a plugin is added. Antidote prints a line while it downloads
  the plugin. Open a new terminal and it is gone.
- Running `chezmoi diff` fails with `map has no entry for key`: a new question
  was added to `.chezmoi.toml.tmpl` that this Mac has not answered yet. Run
  `chezmoi init` once.
- Ghostty also reads `~/Library/Application Support/com.mitchellh.ghostty/`,
  and that file wins over `~/.config/ghostty/config`. Remove any conflicting
  options there.
- To see the exact package list chezmoi would install on this Mac, run
  `chezmoi execute-template < ~/dotfiles/home/.chezmoiscripts/run_onchange_before_brew-bundle.sh.tmpl`.