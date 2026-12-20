use std/log

const CHANNEL = "https://download2.interactivebrokers.com/installers/ibgateway/latest-standalone"
const URL = $"($CHANNEL)/ibgateway-latest-standalone-macos-arm.dmg"
const VENDOR = 'anchor apple generic and certificate leaf[subject.OU] = "L6H6D9Q7DY"'

def bundle-value [app: string, key: string]: nothing -> string {
  let plist = ($app | path join Contents Info.plist)
  ^plutil -extract $key raw $plist
}

def install-gateway [volume: path, applications: string]: nothing -> string {
  let installers = (ls $volume
    | get name
    | where ($it | path basename) =~ '^IB Gateway [0-9]+\.[0-9]+ Installer\.app$')
  if ($installers | length) != 1 {
    log error "Expected exactly one IB Gateway installer in the disk image."
    return null
  }
  let installer = ($installers | first)
  ^codesign --verify --deep --strict -R $"=($VENDOR)" $installer
  let name = ($installer | path basename | str replace ' Installer.app' '')
  let build = (bundle-value $installer CFBundleVersion)
  let destination = ($applications | path join $name)
  let app = ($destination | path join $"($name).app")
  let receipt = ($destination | path join .install4j .installSuccess)
  if ($receipt | path exists) and ($app | path exists) and (bundle-value $app CFBundleVersion) == $build {
    log info $"($name) build ($build) is already installed."
    return $app
  }

  let processes = (^ps -ax -o comm=)
  if ($processes | lines | any {|path| $path =~ '/IB Gateway [0-9]+\.[0-9]+\.app/Contents/MacOS/' }) {
    log error "Quit IB Gateway before updating. No running session was stopped."
    return null
  }
  let executable = (bundle-value $installer CFBundleExecutable)
  let runner = ($installer | path join Contents MacOS $executable)
  log info $"Installing ($name) build ($build)..."
  ^$runner -q -dir $destination
  if not ($receipt | path exists) or (bundle-value $app CFBundleVersion) != $build {
    log error $"The installer did not produce ($name) build ($build). The Dock was not changed."
    return null
  }
  $app
}

def update-launcher [launcher: string, app: string]: nothing -> nothing {
  if not ($launcher | path exists) or ($launcher | path expand) != $app {
    ^/bin/ln -sfh $app $launcher
  }
  let name = ($app | path dirname | path basename)
  let shortcut = ($env.HOME | path join Desktop $name)
  if ($shortcut | path type) == symlink and ($shortcut | path expand) == $app {
    rm $shortcut
  }

  let dock = (^dockutil --list)
  let gateways = ($dock
    | lines
    | parse --regex '^(?<label>[^\t]+)\t(?<url>[^\t]+)\tpersistentApps\t'
    | where label =~ '^IB Gateway( [0-9]+\.[0-9]+)?(\.app)?$')
  if ($gateways | length) == 1 and ($gateways.0.url | url decode) == $"file://($app)/" { return }
  for gateway in ($gateways | skip 1) {
    ^dockutil --remove $gateway.label --no-restart
  }
  if ($gateways | is-empty) {
    ^dockutil --add $app --before "Trader Workstation"
  } else {
    ^dockutil --add $app --replacing $gateways.0.label
  }
}

def "main repair" []: nothing -> nothing {
  let launcher = ($env.HOME | path join Applications "IB Gateway.app")
  if ($launcher | path type) == symlink and ($launcher | path exists) {
    update-launcher $launcher ($launcher | path expand)
  }
}

def eject-installer [volume: string]: nothing -> nothing {
  if not ($volume | path exists) { return }
  try {
    ^diskutil eject $volume
  } catch {|err|
    log error $err.rendered
    ^diskutil eject force $volume
  }
}

def "main check" []: nothing -> nothing {
  let response = (http get --raw --max-time 15sec $"($CHANNEL)/version.json")
  let release = ($response
    | str trim
    | parse --regex '^ibgatewaylatest_callback\((?<json>\{.*\})\);$'
    | first
    | get json
    | from json
    | get buildVersion)
  let series = ($release
    | parse --regex '^(?<series>[0-9]+\.[0-9]+)(?:\.[0-9]+[a-z]*)?$'
    | first
    | get series)
  let name = $"IB Gateway ($series)"
  let destination = ($env.HOME | path join Applications $name)
  let app = ($destination | path join $"($name).app")
  let jar = ($destination | path join jars $"jts4launch-($series | str replace --all '.' '').jar")
  if not ($app | path exists) or not ($jar | path exists) {
    print $"IB Gateway ($release) is available and was not found in ~/Applications."
    return
  }
  let manifest = (^unzip -p $jar META-INF/MANIFEST.MF)
  let installed = ($manifest
    | lines
    | parse 'Implementation-Version: {build}'
    | get --optional 0.build)
  if $installed == null {
    log warning $"IBKR lists ($release), but ($name) does not report an exact build."
    return
  }
  if $installed == ($release | str replace --all '.' '') {
    print $"IB Gateway ($release) is up to date."
  } else {
    print $"IBKR lists ($release); installed build: ($installed)."
  }
}

def main []: nothing -> nothing {
  if $nu.os-info.name != "macos" or $nu.os-info.arch != "aarch64" {
    log error "This updater requires Apple Silicon macOS."
    exit 1
  }
  let applications = ($env.HOME | path join Applications)
  let launcher = ($applications | path join "IB Gateway.app")
  if ($launcher | path type) not-in [null symlink] {
    log error $"Move ($launcher) out of the way before updating; it is not a symlink."
    exit 1
  }
  mkdir $applications

  let temporary = (^mktemp -d | str trim)
  let dmg = ($temporary | path join ibgateway.dmg)
  let volume = ($temporary | path join installer)
  let result = (try {
    log info "Downloading the latest IB Gateway installer..."
    http get --max-time 15sec $URL | save --raw $dmg
    ^diskutil image attach --nobrowse --readOnly --mountPoint $volume $dmg
    let app = (install-gateway $volume $applications)
    if $app == null {
      false
    } else {
      update-launcher $launcher $app
      log info $"Dock launcher: ($app)"
      true
    }
  } catch {|err|
    log error $err.rendered
    false
  })
  eject-installer $volume
  rm --recursive $temporary
  if not $result { exit 1 }
}
