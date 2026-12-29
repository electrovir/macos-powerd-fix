# macOS powerd fix

Sometimes macOS's power manager, `powerd`, jams. It starts refusing every new power assertion with `0xe00002bd` (`kIOReturnNoMemory`) even though only a handful are actually held. Waking the displays needs one of those assertions, so the screens stay black no matter what you press. Everything else keeps running, so the Mac looks frozen but isn't.

You can confirm it's happening with this command, which exits with `Failed to create PreventUserIdleSystemSleep assertion` while `powerd` is jammed:

```bash
caffeinate -i -t 1
```

## Fix it right now

Restart `powerd`. launchd starts a fresh one right away and the screens wake. From another machine:

```bash
ssh -t <your-mac> 'sudo kill $(pgrep -x -u root powerd)'
```

Passing the command to `ssh` skips your login shell's startup, which can hang while `powerd` is jammed.

## Fix it automatically

[`install.sh`](install.sh) installs a LaunchDaemon that checks `powerd` every 2 minutes and restarts it when it refuses assertions. It's named `com.<your-username>.powerd-watchdog`.

```bash
curl -fsSL https://raw.githubusercontent.com/electrovir/macos-powerd-fix/HEAD/install.sh -o install.sh
less install.sh # read it first: it installs a daemon that runs as root
bash install.sh
```

It asks for your password through `sudo`. Running it again replaces the existing install.

## Check on it

```bash
sudo launchctl print "system/com.$(whoami).powerd-watchdog" | grep -E 'runs|last exit code'
cat /var/log/powerd-watchdog.log
```

The log only gets a line when the daemon actually restarts `powerd`.

## Uninstall

```bash
sudo launchctl bootout "system/com.$(whoami).powerd-watchdog"
sudo rm "/Library/LaunchDaemons/com.$(whoami).powerd-watchdog.plist" /var/log/powerd-watchdog.log
```
