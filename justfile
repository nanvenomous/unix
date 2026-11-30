# see fastfetch system info
default:
  #!/usr/bin/env bash
  fastfetch 

# battery health statistics
battery:
  #!/usr/bin/env bash
  battery

# show a preview of temp, rain, wind for 3 days
weather:
  #!/usr/bin/env nu
  def to-12hr [t: string] {
      let h = ($t | into int) // 100
      if $h == 0 { "12:00 AM" } else if $h < 12 { $"($h):00 AM" } else if $h == 12 { "12:00 PM" } else { $"($h - 12):00 PM" }
  }
  http get "https://wttr.in/Chicago?format=j1" | from json | get weather
  | enumerate
  | each { |day|
      print $"\n── ($day.item.date | into datetime | format date "%A") · ($day.item.date) ──────────────"
      print ($day.item.hourly | where ($it.time | into int) >= 600 | each { |h|
          {
              time: (to-12hr $h.time),
              temp_c: $h.tempC,
              rain_%: $h.chanceofrain,
              wind_mph: $h.windspeedMiles,
          }
      } | table)
  }
  | ignore

# changes resolution in brave and foot terminal font size, kills all terminals
size:
  #!/usr/bin/env nu

  let braveConfFile = ($env.HOME | path join ".config/brave-flags.conf")
  let braveScaleRaw = input "Brave scale factor (0.5–1.5): "
  let braveScale = try { $braveScaleRaw | into float } catch { error make { msg: "Not a number" } }
  if $braveScale < 0.5 or $braveScale > 1.5 {
      error make { msg: $"($braveScale) is out of range \(0.5–1.5\)" }
  }
  open --raw $braveConfFile
  | str replace --regex '(?m)^--force-device-scale-factor=[\d.]+' $"--force-device-scale-factor=($braveScale)"
  | save --force $braveConfFile

  ^pkill -f brave | complete

  let font = "JetBrainsMono Nerd Font Mono"
  let footSizeRaw = input "Foot font size (8–20): "
  let footSize = try { $footSizeRaw | into int } catch { error make { msg: "Not a number" } }
  if $footSize < 8 or $footSize > 20 {
      error make { msg: $"($footSize) is out of range \(8–20\)" }
  }

  let styles = [
      [key style];
      ["font" "Bold"]
      ["font-bold" "ExtraBold"]
      ["font-italic" "Bold Italic"]
      ["font-bold-italic" "ExtraBold Italic"]
  ]

  let footConfigFile = $styles | each { |row|
      $"($row.key)=($font):style=($row.style):size=($footSize)"
  } | str join "\n"

  $footConfigFile | save --force ~/.config/foot/font.ini

  ^swaymsg exec "nu -c 'sleep 100ms; setsid foot --server'"
  ^pkill foot | complete

# show all running docker processes
docker-ps:
  #!/usr/bin/env nu
  docker ps --format json | lines | each { from json } | select Names Status Image ID

# show tracked dotfiles system to system
git-ls-tree:
  #!/usr/bin/env nu
  git --work-tree $env.HOME --git-dir $"($env.HOME)/.unx" ls-tree mainline --name-only -r

# update the operating system
update:
  #!/usr/bin/env bash
  sudo pacman -Syu --noconfirm

# update aur packages
update-yay:
  #!/usr/bin/env bash
  yay -Syu --noconfirm

# update and refresh pacman keyring
update-keyring:
  #!/usr/bin/env bash
  sudo pacman -S archlinux-keyring
  sudo pacman-key --populate archlinux
  sudo pacman-key --refresh

# list all deliberately installed packages
packages:
  #!/usr/bin/env nu
  let explicit = (^pacman -Qqett | lines | uniq)
  let base_devel = (try {
    ^pacman -Qqg base-devel e>| ignore | lines | uniq
  } catch {
      []
    })

  $explicit | where {|pkg| $pkg not-in $base_devel }

# list all custom executables tracked with the system
local-bin:
  #!/usr/bin/env nu
  cd ~/.local/bin
  ls -l | where type == "file" and mode =~ "x" | get name

# fuzzy search processes to kill (searchable by name, cmd, status, or port)
kill:
  #!/usr/bin/env nu

  let port_map = (
    ^sudo ss -tulnp
    | from ssv -m 1
    | where { |row| (($row | get -o Peer) | default "" | str contains "pid=") }
    | each {|row|
      let port = ($row.Local | split row ":" | last)
      let pid  = ($row.Peer | parse --regex 'pid=(?P<pid>\d+)' | get -o 0.pid)
      if ($pid != null) { { pid: ($pid | into int), port: $port } }
    }
    | compact
    | group-by pid
    | transpose key rows
    | each {|r| { pid: ($r.key | into int), ports: ($r.rows | get port | str join ",") }}
  )

  let pids = (
    ps
    | sort-by name
    | each {|p|
      let cmd = try {
        open $"/proc/($p.pid)/cmdline"
        | str replace --all "\u{0}" " "
        | str replace --all "\t" " "
        | str trim
        | str substring 0..60
      } catch { "" }
      $p | insert cmd $cmd
    }
    | join --left $port_map pid
    | each {|p|
      let ports = if ($p.ports == null) { "-" } else { $p.ports }
      $"($p.pid)\t($p.name)\t($p.cmd)\t($p.status)\t($ports)"
    }
    | str join "\n"
    | ^fzf -m --header $"PID\tNAME\tCMD\tSTATUS\tPORTS" --delimiter "\t"
    | lines
    | each {|line| $line | split column "\t" pid name cmd status ports | get pid.0 }
    | into int
  )

  if ($pids | is-not-empty) {
    ^sudo kill -9 ...$pids
  }

# show the current disk space used on the system
disk-space:
  #!/usr/bin/env bash
  duf --only local

# set screen brightness to any value 2-10
brightness num="10":
  #!/usr/bin/env nu
  if {{num}} not-in 2..10 {
    error make {msg: $"brightness must be 2–10, got {{num}}"}
  }
  let pct = {{num}} * 10
  ^brightnessctl s $"($pct)%"

# prune disk space on the system
clean:
  #!/usr/bin/env bash
  docker image prune --filter "until=168h"
  # docker image prune -a --filter "until=168h"
  # sudo pacman -S pacman-contrib
  # paccache -dk2
  sudo paccache -rk2

stopwatch:
  #!/usr/bin/env nu
  let start = date now
  loop {
      print -n $"\r(((date now) - $start) | format duration sec)     "
      sleep 100ms
  }
