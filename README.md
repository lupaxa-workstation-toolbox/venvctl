<p align="center">
  <a href="https://github.com/lupaxa-workstation-toolbox">
    <img src="https://raw.githubusercontent.com/the-lupaxa-project/brand-assets/master/logos/organisations/workstation-toolbox/readme-logo.png" alt="Workstation Toolbox" />
  </a>
</p>

<h1 align="center">Venvctl</h1>

Create, inspect, and remove Python virtual environments from one Bash
script. It can use the stdlib `venv` module or `uv`, and it can search a
tree for environments to list or summarise.

The installed program is one Bash script, `src/venvctl`. It targets macOS
Bash 3.2 and Linux Bash 3.2 or newer.

## Requirements

- Bash 3.2 or newer (`/bin/bash` on macOS is enough)
- Python 3 on `PATH` when the backend is `venv`
- `uv` on `PATH` when the backend is `uv`
- `find`, `du`, and `awk`

## Quick Start

Clone and run the script:

```bash
git clone git@github.com:lupaxa-workstation-toolbox/venvctl.git
cd venvctl
./src/venvctl help
```

To put a checkout on `PATH`:

```bash
cp /path/to/venvctl/src/venvctl ~/bin/venvctl
chmod +x ~/bin/venvctl
```

Homebrew installs that same executable. After a stable release is published
in the tap:

```bash
brew tap the-lupaxa-project/tap
brew trust the-lupaxa-project/tap
brew install venvctl
```

## What it Does

```bash
venvctl create
venvctl create --python python3.12
venvctl create --backend uv
venvctl inspect --directory ~/repos/my-project
venvctl list --root ~/repos
venvctl stats --root ~/repos
venvctl freeze > requirements.txt
venvctl delete --force
eval "$(venvctl activate)"
```

> **Note:** `activate` prints a `source` command. It does not change the
> current shell. Run `eval "$(venvctl activate)"`.

## Commands

| Command  | Purpose                          |
| -------- | -------------------------------- |
| activate | Print the activation command     |
| create   | Create a virtual environment     |
| delete   | Delete a virtual environment     |
| doctor   | Check environment health         |
| freeze   | Export installed dependencies    |
| inspect  | Display environment information  |
| list     | Discover virtual environments    |
| outdated | List outdated packages           |
| packages | List installed packages          |
| rebuild  | Recreate a virtual environment   |
| stats    | Display collection statistics    |
| upgrade  | Upgrade packaging tools          |

`list` and `stats` walk `--root` and skip `.git` directories. The other
commands use `--directory` and the environment name.

`delete` asks before it removes anything. `--force` skips that question.
It refuses a symbolic link, and it refuses the environment that is
currently active.

`rebuild` deletes the environment and creates it again. Installed
packages are not kept.

## Options

- `-d`, `--directory PATH` — project directory (default: `.`)
- `-r`, `--root PATH` — search root for `list` and `stats`
- `-n`, `--name NAME` — environment directory name (default: `.venv`)
- `-p`, `--python PYTHON` — Python interpreter (default: `python3`)
- `-b`, `--backend BACKEND` — `venv` or `uv` (default: `venv`)
- `-f`, `--force` — skip confirmation prompts
- `-h`, `--help` — display help

## Environment Variables

| Variable     | Default |
| ------------ | ------- |
| VENV_BACKEND | venv    |
| VENV_NAME    | .venv   |
| VENV_PYTHON  | python3 |
| VENV_ROOT    | .       |

Command-line options override these.

<a href="https://github.com/the-lupaxa-project">
    <img src="https://raw.githubusercontent.com/the-lupaxa-project/brand-assets/master/logos/components/footer-for-child-orgs.svg" alt="The Lupaxa Project Footer" width="100%" />
</a>
