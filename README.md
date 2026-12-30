# cocaine

`caffeinate`, but your Mac also stays awake with the lid closed.

```bash
brew install rorydotgg/tap/cocaine
```

## Use

```bash
cocaine              # awake until you press Ctrl-C
cocaine -t 3600      # awake for an hour
cocaine make build   # awake until the command finishes
cocaine --doctor     # check for a sleep override left behind by a crash
```

Any other options go straight to `caffeinate`, so `man caffeinate` covers the rest.

It asks for your password because closing the lid is controlled by
`sudo pmset -a disablesleep`. Normal sleep comes back when cocaine exits, even if its
terminal is closed. One session runs at a time.

> [!WARNING]
> A Mac that is awake with the lid closed gets warm and drains its battery. Don't put it
> in a bag while cocaine is running.

If the Mac loses power mid-session, macOS remembers the setting and lid sleep stays off.
Run `cocaine --doctor` to turn it back on.

## Test

```bash
tests/test.sh
```

The tests use stand-ins for `pmset`, `sudo` and `caffeinate`, so they never touch your
real sleep settings.

## Licence

MIT
