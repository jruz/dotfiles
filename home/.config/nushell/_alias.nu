alias pl = ^nvim PLAN.md
alias ag = ^nvim AGENTS.md

alias dotfiles = cd ~/dev/dotfiles
alias dot = cd ~/dev/dotfiles
alias dev = cd ~/dev/projects
alias dl = cd ~/Downloads
alias mega = cd ~/Mega
alias conf = cd ~/.config

alias al = ^nvim ~/.config/nushell/_alias.nu
alias fu = ^nvim ~/.config/nushell/_functions.nu

alias i3conf = ^nvim ~/.config/i3/config
alias i3sconf = ^nvim ~/.config/i3status/config
alias gconf = ^nvim ~/.config/ghostty/config
alias aconf = ^nvim ~/.config/alacritty/alacritty.toml
alias kconf = ^nvim ~/.config/kitty/kitty.conf
alias nvconf = ^nvim ~/.config/nvim/init.lua
alias vconf = ^nvim ~/.vimrc
alias tmconf = ^nvim ~/.tmux.conf
alias zshconf = ^nvim ~/.zshrc
alias econf = ^nvim ~/.config/doom
alias hconf = ^hx ~/.config/helix/config.toml
alias nuconf = ^nvim ~/.config/nushell
alias rtxconf = ^nvim ~/.config/rtx/config.toml
alias zeconf = ^nvim ~/.config/zellij/config.kdl

alias j = ^just
alias jt = ^just tmux
alias ji = ^just install
alias js = ^just setup

alias ze = ^zellij
alias zl = ^zellij list-sessions
alias zml = ^zellij action move-tab left
alias zmr = ^zellij action move-tab right

alias rconf = ^sudo --edit /boot/efi/EFI/refind/refind.conf # nu-lint-ignore: dangerous_file_operations
alias ngconf = ^sudo --edit /etc/nginx/nginx.conf # nu-lint-ignore: dangerous_file_operations

alias hms = ^just --justfile ~/dev/dotfiles/justfile home-manager::switch
alias hme = ^just --justfile ~/dev/dotfiles/justfile home-manager::edit

alias nds = ^just --justfile ~/dev/dotfiles/justfile nix-darwin::switch
alias nde = ^just --justfile ~/dev/dotfiles/justfile nix-darwin::edit

alias off = ^shutdown -h now
alias x = exit
alias q = exit
alias p = ^sudo pacman -Sy
alias a = ^yay -Sya --nocleanmenu --noeditmenu --nodiffmenu --noremovemake --cleanafter
alias upp = ^sudo pacman -Syu
alias upa = ^pacaur -k
alias logs = ^journalctl -ef
alias dnsconf = ^sudo --edit /etc/resolv.conf # nu-lint-ignore: dangerous_file_operations
alias disks = ^lsblk -o NAME,SIZE,FSTYPE,PARTLABEL,MOUNTPOINT -e 7
alias errors = ^journalctl -xe
alias sx = ^startx
alias sxe = ^startx ~/dev/dotfiles/X/home/.xinitrc
alias awk = ^gawk
alias fda = ^fd --hidden --no-ignore

alias dhcr = ^sudo systemctl restart dhcpcd.service

alias eon = ^sudo ip link set dev ens9 up
alias eoff = ^sudo ip link set dev ens9 down

alias woff = ^nmcli radio wifi off
alias won = ^nmcli radio wifi on
alias ws = ^nmcli connection show
alias wa = ^netctl-auto current
alias wl = ^nmcli device wifi list ifname wlp0s20u1
alias wm = ^sudo wifi-menu enp0s20u1
alias wi = http get ipinfo.io

alias la = ^lsd --almost-all --group-dirs=first --human-readable --long
alias las = ^lsd --almost-all --group-dirs=first --human-readable --long --dereference
alias lad = ^lsd --almost-all --group-dirs=first --human-readable --long --sort=time

alias hosts = ^sudo --edit /etc/hosts # nu-lint-ignore: dangerous_file_operations
alias cls = clear
alias .. = cd ..
alias ... = cd ../..
alias vimstall = ^vim +PluginInstall +qall

alias tms = ^tmuxinator start
alias tml = ^tmux ls

alias dps = ^docker ps
alias dpsa = ^docker ps -a

alias da = ^direnv allow

alias n = ^npm
alias tags = ^ctags -R --exclude=.git --exclude=node_modules
alias tf = ^terraform

alias ay = ^agy --dangerously-skip-permissions
alias ayc = ^agy --dangerously-skip-permissions --continue
alias cl = ^claude --dangerously-skip-permissions --dangerously-load-development-channels server:woodpecker-channel
alias clc = ^claude --dangerously-skip-permissions --dangerously-load-development-channels server:woodpecker-channel --continue
alias co = ^codex --dangerously-bypass-approvals-and-sandbox --no-daemon
alias pic = ^pi --continue
alias pi-debug = ^pi --extension ~/dev/projects/pi-extensions/extensions/chat-preview.ts
alias pi-no-hooks = ^pi --no-extensions --extension ~/dev/projects/pi-extensions/extensions/status-line.ts

alias g = ^git
alias ga = ^git add
alias gaa = ^git add -A
alias gap = ^git add -p
alias gb = ^git branch
alias gbc = ^git remote prune origin
alias gca = ^git commit --amend --no-edit
alias gcd = ^git checkout dev
alias gcm = ^git checkout main
alias gco = ^git checkout
alias gcob = ^git checkout -b
alias gcp = ^git cherry-pick
alias gcpc = ^git cherry-pick --continue
alias gcpn = ^git cherry-pick --no-commit
alias gd = ^git diff
alias gdd = ^git diff dev
alias gdl = ^git diff HEAD^ HEAD
alias gdm = ^git diff main
alias gds = ^git diff --cached
alias gf = ^git fetch
alias gmd = ^git merge dev
alias gpl = ^git pull --rebase
alias gps = ^git push
alias gpsf = ^git push --force
alias gr = ^git reset
alias grd = ^git rebase dev
alias grh = ^git reset HEAD~
alias grs = ^git rebase --skip
alias gs = ^gs
alias gst = ^git stash --include-untracked
alias gstp = ^git stash pop
alias gwip = ^git commit -m "WIP"
alias lg = ^lazygit
alias gv = ^git-viewer

alias ubuntu = ^lsb_release -a
