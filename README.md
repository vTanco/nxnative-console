# Console for nxnative

**Console** is a home screen for the games you built with [nxnative](https://github.com/seedds/nxnative). It shows them as a row of covers, like a console's home screen, and you drive it with a game controller. Plug the Mac into the TV, turn on the controller, pick a game.

![Console in action: the controller turns on, Console comes up, a game starts, HOME brings it back](docs/demo.gif)

![Home screen](docs/home.png)

## What it does

- **Finds your games by itself.** Every app nxnative built (`org.nxnative.*`) in `/Applications` or `~/Applications` shows up, with its icon as the cover. The game you played last comes first.
- **Comes up when a controller connects.** It waits in the background from login and opens full screen when you turn on a Bluetooth or USB controller. With a TV or monitor plugged in, it opens on that screen, not on the Mac's own.
- **Starts the game straight away.** A opens the selected game with the settings you saved in its launcher, without showing the settings window. When the game ends, you are back on the home screen.
- **Goes back home from a game.** Hold HOME for about a second in a game to quit it and come back. When macOS keeps HOME for itself (its Home button setting for apps is the system's, so HOME opens the Games app), Console comes up over the game and asks: A quits the game and brings you home, B goes back to it. Games Console starts also get their own hold-HOME prompt in the Mac's language. After you exit to the desktop, a press of HOME or OPTIONS (+) brings Console back.
- **Game settings with the controller.** Press X on a game for its launch settings (frame rate, console mode, language, display mode, rumble, upscaling and the rest its settings window offers) and change them with ◀ ▶. They are saved where the game's own settings window keeps them, so both always agree.
- **Players.** Four players, each with their own saves: press Share / View / − (or choose **Change player** in the options) and pick who is playing. Player 1 plays with the game's usual save, the one a start from Finder uses; players 2 to 4 get their own.
- **Time played and the controller's battery.** The selected game shows how long it has been played (started from Console or from Finder), and the top bar shows the controller's battery next to the Mac's. A DualShock 4 on Bluetooth reports its battery only once it is asked for its full data reports, so Console asks it when it connects (which also gives macOS its motion sensors).
- **Sound from the couch.** Choose where the sound goes in **Sound**: the TV when one is plugged in, any output by name (the Mac's speakers, the TV, AirPods...) or as it is. L1 and R1 turn the Mac's volume down and up on the home screen, with a bar on screen. Console's own sounds and music keep the same loudness whatever that volume (as far as full scale allows), so the volume you set is the games'.
- **The TV's picture.** **TV picture** lists the TV's resolutions and refresh rates (120 Hz on a TV and cable that do it). A new mode goes back to the one before after 15 seconds unless you keep it with A, so a mode the TV cannot show puts nothing at risk.
- **Controllers.** **Controllers** lists the connected ones with their battery, and **Add a controller** pairs a new one over Bluetooth without a mouse: put it in pairing mode, pick it from the list.
- **A living home screen.** The selected game's cover, blurred, fills the background and fades from one game to the next. **Background music** (off by default) plays a soft ambient pad made on the fly while Console is on screen.
- **Mods and cheats from the couch.** Press Y on a game to see its mods and cheats and switch each one on or off with A. Console writes what nxnative reads at the game's next start, so the change applies the next time you play.
- **Turns the controller off.** Choose **Turn off the controller and exit** (or put the Mac to sleep from the options) and the Bluetooth controller goes to sleep.
- **Sound where you want it.** When Console comes up with a TV plugged in (HDMI, or DisplayPort through a USB-C dock), the TV becomes the Mac's sound output. Some docks pass no sound to the TV, and macOS often moves the output to the TV by itself: `defaults write io.github.vtanco.console audioOutput -string mac` keeps it on the Mac's own speakers instead, and `off` leaves it as it is.
- **Pointer out of the way.** When a game starts, the pointer moves to a corner of the Mac's own screen (or of the only screen), off the picture.
- **Speaks your Mac's language.** English, Spanish, French, German, Italian and Portuguese, following System Settings › General › Language & Region; English for any other language.
- **Has an opening animation** when it comes up.

| Opening | Options |
|---|---|
| ![Opening](docs/opening.png) | ![Options](docs/options.png) |

| Game settings | Players |
|---|---|
| ![Game settings](docs/settings.png) | ![Players](docs/players.png) |

![Mods and cheats](docs/addons.png)

## Requirements

- An Apple silicon Mac with **macOS 14** or later.
- **Xcode** or its command line tools (`xcode-select --install`), which you already have if you build games with nxnative.
- Games built with nxnative as Mac apps (`--platform mac-app`) in `/Applications` or `~/Applications`.
- A game controller macOS supports: Xbox, PlayStation, Nintendo Switch Pro Controller and Joy-Con, or another MFi controller.

## Install

```bash
git clone https://github.com/vTanco/nxnative-console.git
cd nxnative-console
./install.sh
```

The script builds Console on your Mac, installs it in `/Applications` and adds a login agent so it waits in the background. Because it is built on your own Mac, Gatekeeper does not block it. `./install.sh --no-autostart` installs the app without the login agent; then you open Console yourself.

To update, run `git pull` and `./install.sh` again. To remove it, run `./uninstall.sh` (your games are not touched).

## Controls

| Controller | Keyboard | |
|---|---|---|
| D-pad or left stick | ← → | Choose a game |
| A | Return | Play |
| X (□ on PlayStation, Y on Nintendo) | X | Settings of the selected game; ◀ ▶ change one |
| Y (△ on PlayStation, X on Nintendo) | Y | Mods and cheats of the selected game |
| Share / View / − | P | Who is playing |
| L1 / R1 | − / = | Volume down / up |
| + (Menu / Options) | Tab | Options |
| B | Esc | Close the options or a panel |
| Hold HOME in a game | | Quit the game and come back |
| HOME or OPTIONS (+), on the desktop | | Bring Console back |
| | Esc on the home screen | Exit to the desktop |

On Nintendo controllers, A is the right-hand button, as on the Switch; on others it is the bottom one. If they come out swapped, choose **Swap the A and B buttons** in the options.

**Options:** game settings, mods and cheats, change player, sound, TV picture, controllers, background music, play with the game's settings window (to change resolution, frame rate and so on before playing), refresh the list, swap A and B, exit to the desktop, turn off the controller and exit, put the Mac to sleep (which turns the controller off too).

Turning the controller off closes its Bluetooth connection, so the first time macOS asks to let Console use Bluetooth. A USB controller stays on.

## Tips

- **Apple's Games app.** HOME on the controller opens it on recent macOS. Console closes it as it opens and comes up in its place (unless a game runs), so HOME works as a console's home button. `defaults write io.github.vtanco.console replaceGamesApp -bool false` turns that off.
- **HOME opens Launchpad or the Games app?** macOS can keep the controller's HOME button for itself, and then no app sees it. Turn that off in System Settings › Game Controllers › your controller, so holding HOME in a game reaches Console. On the desktop, OPTIONS (+) brings Console back either way.
- **Log.** `~/Library/Logs/Console/console.log` records controllers connecting and disconnecting and why Console came up or not.
- **Quitting a game with HOME** is like pressing ⌘Q: progress the game has not saved is lost, as on a console.
- **Players' saves.** Player *n* (2 to 4) saves in `~/Library/Application Support/nxnative/<title ID>/profiles/<n>/save`, which Console hands to the game as `DM_SAVE` when it starts it. Name the players with `defaults write io.github.vtanco.console playerNames -array "Ana" "Luis" "Marta" "Pablo"`. A game started from Finder always uses player 1's save.
- **Mods and cheats, where they live.** Everything is in nxnative's folder for the game, `~/Library/Application Support/nxnative/<title ID>/`:
  - *Mods:* one folder per mod in `mods/`, each with its `romfs/` (and `exefs/`) inside, as mods come from GameBanana. A mod is on when its `romfs` folder is in the `DM_ROMFS_OVERLAY=` line of `env.txt` there. When two mods replace the same file the first one in that line wins; Console keeps each game's order, so a mod switched off and on again goes back to its place. A folder whose name starts with `00_` holds files several mods share (a merged size table or merged texts): it is not listed, and stays on, first, while any mod is on.
  - *Cheats:* `cheats/<build ID>.txt` in Atmosphère format (a `[Name]` line before each cheat), with the ones switched on in `<build ID>.enabled`, the same file nxnative's Cheats menu uses. Credits such as "(made by …)" are left out of the names on screen.
  - `Console --addons-toggle <bundle id> <mod folder or cheat name>` switches one from a script.
- **Games from other ports.** To list an app that nxnative did not build, put its bundle identifier on a line of `~/Library/Application Support/Console/extra.txt` (find it with `osascript -e 'id of app "App Name"'`), then choose Refresh the list.
- **Notification banners.** While Console is in front it closes the banners in the top right corner (a controller cannot reach their close button). That needs Accessibility: macOS asks the first time Console comes up; turn Console on in System Settings › Privacy & Security › Accessibility. Signed ad hoc, each build is a new app to macOS and the permission is lost at every update: run `scripts/make-signing-identity.sh` once (it makes a self-signed code signing certificate in your login keychain; no Apple account) and `./install.sh` signs Console with it, so the permission stays. If you had already allowed an older build, remove Console from the Accessibility list and allow it again.
- **No notifications while you play.** Add the **Gaming** Focus in System Settings › Focus and turn it on automatically *when a game controller is connected*: it comes on with Console and goes off with the controller.
- **A console-like setup.** Keep the Mac on a USB-C dock with power and HDMI. Turn on the controller and Console comes up on the TV.

## How it works

Console is one Swift file ([`Sources/main.swift`](Sources/main.swift)): SwiftUI for the screen, the GameController framework for the controller (with background monitoring, so HOME works while a game is in front), and the nxnative launcher's own `window.show` preference to skip its settings window. It is put back when the game ends, so opening a game from Finder still shows its settings.

`./build.sh` builds `build/Console.app` without installing it. `Console --snapshot file.png [--menu] [--intro] [--lang xx]` draws the screen into a PNG at 1920x1080 and exits.

## Like it?

If Console is useful to you, a ⭐ on [the repository](https://github.com/vTanco/nxnative-console) helps other nxnative players find it. Bug reports and ideas are welcome in [Issues](https://github.com/vTanco/nxnative-console/issues).

## License

MIT. Console is not affiliated with Nintendo or with the nxnative project. It only launches the apps you built yourself.
