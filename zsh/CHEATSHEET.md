# 🖥️ Terminal Cheatsheet

---

## ⌨️ Zsh Keybindings

| Key | Description |
|:---|:---|
| `↑` / `↓` | Search history by typed prefix (history-substring-search) |
| `j` / `k` (normal mode) | Navigate history in vi-mode |
| `Ctrl+R` | Fuzzy reverse history search with fzf |
| `Ctrl+T` | Select file with fzf (bat preview) |
| `Alt+C` / `Ctrl+F` | Browse directories with fzf (eza tree preview) |
| `Esc Esc` | Prepend `sudo` to the current command (OMZ sudo plugin) |
| `Tab` | Interactive completion with fzf-tab |
| `Tab Tab` | Navigate completion menu |
| `cmd **<Tab>` | fzf native completion trigger (e.g. `git add **`) |
| `Esc` | Switch to vi-mode normal mode |
| `i` | Switch to vi-mode insert mode |
| `v` (normal mode) | Edit command in `$EDITOR` |

> Keybindings and deferred CLI tools are loaded by zinit turbo (`wait"0a"`..`wait"0c"`)
> — they load asynchronously right after the first prompt renders (no multi-second
> delay). The fzf palette is theme-independent (dark gray + muted orange) and renders
> identically in any terminal scheme.

---

## 🔤 Abbreviations (Expand with Space)

### Git
| Abbreviation | Expands To |
|:---|:---|
| `g` | `git` |
| `ga` | `git add` |
| `gaa` | `git add --all` |
| `gcm` | `git commit -m` |
| `gca` | `git commit --amend` |
| `gco` | `git checkout` |
| `gcb` | `git checkout -b` |
| `gd` | `git diff` |
| `gds` | `git diff --staged` |
| `gf` | `git fetch` |
| `gl` | `git pull` |
| `gp` | `git push` |
| `gpf` | `git push --force-with-lease` |
| `gss` | `git status` |
| `gst` | `git stash` |
| `gstp` | `git stash pop` |
| `glog` | `git log --oneline --graph --decorate` |
| `grb` | `git rebase` |
| `grbi` | `git rebase -i` |
| `grs` | `git restore` |
| `grss` | `git restore --staged` |

### Docker
| Abbreviation | Expands To |
|:---|:---|
| `dk` | `docker` |
| `dkc` | `docker compose` |
| `dkcu` | `docker compose up -d` |
| `dkcd` | `docker compose down` |
| `dkcl` | `docker compose logs -f` |
| `dkps` | `docker ps` |
| `dkpsa` | `docker ps -a` |
| `dkrm` | `docker rm` |
| `dkrmi` | `docker rmi` |
| `dkex` | `docker exec -it` |

### System & Other
| Abbreviation | Expands To |
|:---|:---|
| `syu` | `sudo dnf upgrade` |
| `syi` | `sudo dnf install` |
| `syr` | `sudo dnf remove` |
| `syss` | `dnf search` |
| `...` | `cd ../..` |
| `....` | `cd ../../..` |
| `e` | `nvim` |
| `lg` | `lazygit` |

---

## 📁 Aliases

| Alias | Command |
|:---|:---|
| `c` | `clear` |
| `q` | `exit` |
| `..` | `cd ..` |
| `ls` | `eza --icons --group-directories-first` |
| `ll` | `eza --icons --all --long --group --no-quotes --time-style=... --group-directories-first` (user and group columns, `Thu Nov 26 20:12:04 2026` dates) |
| `lt` | `eza --icons --tree --level=2` |
| `grep` | `rg` (ripgrep; flags differ from GNU grep, use `command grep` for the original) |
| `cat` | `bat` (syntax highlighted) |
| `rm` | `trash` (only if installed; use `command rm` for a real delete) |
| `n` / `vi` / `vim` | `nvim` |
| `lvim` | nvim with LazyVim profile |
| `lzd` | `lazydocker` |
| `cphist` | Copy the last command to the Wayland clipboard |

### Functions
| Function | Description |
|:---|:---|
| `dt` | `cd` to the dotfiles repository root |
| `cdtmp` | `cd` into a fresh temporary directory |
| `y` | Open yazi and `cd` to the last visited directory on exit |
| `gb` / `glf` / `gt` | Interactive fzf git helpers (see below) |

### Tmux
| Alias | Command |
|:---|:---|
| `tm` | `tmux attach -t main` (creates if not exists) |
| `ta` | `tmux attach -t <name>` |
| `tl` | `tmux list-sessions` |
| `tk` | `tmux kill-session -t <name>` |
| `tnew` | `tmux new-session -s <name>` |

---

## 🛠️ Tool Commands

### zoxide (smart cd)
| Command | Description |
|:---|:---|
| `cd <dir>` | cd via zoxide (learns from history) |
| `cd <partial>` | Finds a previously visited directory by partial name |
| `cdi` | Interactive directory selection with fzf |

### fzf
| Command | Description |
|:---|:---|
| `fzf` | Fuzzy filter via pipe |
| `vim $(fzf)` | Select and open a file with fzf |


### bat (enhanced cat)
| Command | Description |
|:---|:---|
| `cat <file>` | Syntax highlighted viewing |
| `bat --plain <file>` | Plain view without line numbers |
| `bat -A <file>` | Show invisible characters |

### fd (fast find)
| Command | Description |
|:---|:---|
| `fd <name>` | Search files/directories |
| `fd -e py` | Find only `.py` files |
| `fd -H <name>` | Include hidden files |
| `fd -t d <name>` | Search directories only |

### ripgrep (fast grep)
| Command | Description |
|:---|:---|
| `rg <pattern>` | Search content in all files |
| `rg <pattern> -t py` | Search only in Python files |
| `rg -i <pattern>` | Case insensitive search |
| `rg -l <pattern>` | List only file names |

### delta (git diff)
| Command | Description |
|:---|:---|
| `git diff` | Automatic syntax-highlighted diff via delta |
| `git show` | Colorful commit view via delta |

### eza (enhanced ls)
| Command | Description |
|:---|:---|
| `eza` | Colorful listing |
| `eza -la` | Long format, including hidden files |
| `eza --tree` | Tree view |
| `eza --git` | Show git status |

### direnv
| Command | Description |
|:---|:---|
| `echo 'export FOO=bar' > .envrc` | Define project env variable |
| `direnv allow` | Mark `.envrc` as trusted |
| Leaving the directory | Variables are automatically unset |

### pay-respects
| Command | Description |
|:---|:---|
| `f` | Corrects and reruns the last failed command (initialized by `tools.zsh`) |

### yazi (file manager)
| Command | Description |
|:---|:---|
| `y` | Open yazi, stay in its directory on exit |
| `hjkl` (inside) | Navigate |
| `Enter` | Open file |
| `Space` | Select |
| `y` → `p` (inside) | Copy → paste |

### lazygit
| Command | Description |
|:---|:---|
| `lg` | Open lazygit TUI |
| `space` (inside) | Stage/unstage |
| `c` (inside) | Commit |
| `P` (inside) | Push |
| `p` (inside) | Pull |

### Interactive git helpers (fzf)
| Function | Description |
|:---|:---|
| `gb` | Pick a local/remote branch and check it out (remote picks create a tracking branch) |
| `glf` | Browse the git log with diff preview; Enter copies the hash |
| `gt` | Pick a tag and show it |

---

## 🧹 Maintenance

| Command | Description |
|:---|:---|
| `zmaint` / `zup` | Update zinit and plugins in parallel, clear stale completions, tool init cache & starship cache, compile plugins, and rebuild `.zcompdump` |

---

## 💡 Tips

> **you-should-use**: If you type a command that has an alias, the terminal will warn you.
> Example: typing `cat file` shows a reminder that the `bat` alias exists. Abbreviations from `abbr.zsh` are not tracked by this plugin, only aliases from `aliases.zsh`.

> **autosuggestions**: As you start typing, a dim gray suggestion appears → press `→` to accept.

> **syntax-highlighting**: While typing, valid commands appear **green**, invalid ones appear **red**.
