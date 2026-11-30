# System Git Configuration

![arch system image](./.rdm/arch_config.png)

### Pulling Unix files (for mac or linux), onto your machine

```bash
cd "${HOME}"

alias cg="git --git-dir=${HOME}/.unx/ --work-tree=${HOME}"

git clone --bare 'https://github.com/nanvenomous/unix.git' "${HOME}/.unx"

cg checkout

# may need to fix conflicts by moving files, then re-run previous command

cg config --local status.showUntrackedFiles no
```

then you can make nushell your shell of choice:
```bash
touch "${HOME}/.config/nushell/local.nu"
chsh -s /usr/bin/nu
```

- [In-depth Guide to tracking dotfiles](https://developer.atlassian.com/blog/2016/02/best-way-to-store-dotfiles-git-bare-repo/)

# To Automate

- [ ] voxtype
    ```bash
    paru -S voxtype
    voxtype setup --download
    voxtype setup gpu
    voxtype setup systemd
    ```
- [ ] [dns with systemd-resolvd](https://wiki.archlinux.org/title/NetworkManager#systemd-resolved)
- [ ] [AMDGPU](https://wiki.archlinux.org/title/AMDGPU)
- [ ] firefox
  - [firefox markdown](https://github.com/KeithLRobertson/markdown-viewer#support-for-local-files-on-linux)
  - nav to [configuration page](about:config) `browser.fullscreen.autohide`
  - [ ] firefox shortcuts

```
map tj nextTab
map tk previousTab
map tn removeTab
map to createTab
map th moveTabLeft
map tl moveTabRight
map tp openCopiedUrlInNewTab

map gb goBack
map gj scrollPageDown
map gk scrollPageUp

map u restoreTab
```

- [teather](https://aur.archlinux.org/packages/tether-git)
```bash
sudo systemctl enable --now avahi-daemon
systemctl --user enable --now tetherd.service
tether --networks
tether --trust-network "<network-id>"
sudo systemctl enable --now tether-btclass@hci0
tether --bt-setup
```
