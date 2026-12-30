# Wallpaper Animator for Omarchy

A bar widget for [Omarchy](https://omarchy.org) that manages animated (video) wallpapers.
Save wallpapers from the [Wallpaper Animator](https://store.steampowered.com/search/?term=wallpaper%20animator)
app by pasting their share links, click one to play it, and optionally recolor the whole
desktop (terminal, bar, borders) to match the video, the same way Omarchy themes do for still wallpapers.

![The widget's card](screenshot.png)

## Why

On Linux, Wallpaper Animator can say a wallpaper is running while nothing changes on screen
under Hyprland. But its **Share** button gives a link to a page with a plain MP4 behind it,
and Omarchy 4 can already play video backgrounds itself. This plugin connects the two.

## Features

- **Paste link**: copy a Wallpaper Animator share link (`https://wallpaperanimator.com/w/…`)
  and press *Paste link*. The video is downloaded to `~/Videos/wallpapers`.
- **Click a thumbnail** to play it as your background, using Omarchy's own background engine,
  so it survives shell restarts and updates.
- **Right-click a thumbnail** (or its palette button) to also theme the desktop from it: a
  palette is pulled from a frame with [Aether](https://github.com/bjarneo/aether) (part of
  Omarchy) and saved as an Omarchy theme named `wa-<name>`, which you can pick again later
  from Omarchy's theme menu.
- The animated loops that ship with Omarchy's stock themes are listed too.
- On the bar icon: right-click plays your next video, middle-click pauses or resumes.
- Any video you drop into `~/Videos/wallpapers` (mp4, webm, mkv, mov) shows up as well.

## Requirements

- Omarchy 4.x (tested on 4.6), which plays video backgrounds natively.
- `curl`, `jq`, `ffmpeg`, `aether`, `wl-clipboard` and `file`. A standard Omarchy install
  already has all of these.

## Install

```bash
omarchy plugin add https://github.com/Orinax/WallpaperAnimator-Omarchy.git --enable
```

Pick where on the bar it goes when asked (it defaults to the right side). If you skipped
enabling it:

```bash
omarchy plugin enable orinax.wallanim
omarchy bar put orinax.wallanim --section right
```

Optional: use it from a terminal too.

```bash
ln -sf ~/.config/omarchy/plugins/orinax.wallanim/bin/wallanim ~/.local/bin/wallanim
```

### Update / remove

```bash
omarchy plugin update orinax.wallanim
omarchy plugin remove orinax.wallanim
```

Removing the plugin keeps your downloaded videos (`~/Videos/wallpapers`) and the themes it
made (`~/.config/omarchy/themes/wa-*`). Delete those yourself if you want them gone.

## Getting a share link

In Wallpaper Animator, save a wallpaper to your library, open it, press **Share** and copy the
link. Then click the bar icon and press **Paste link**.

## Command line

```
wallanim add [URL...]    save share links (no URL: read the clipboard)
wallanim list [--json]   your videos, then the loops Omarchy's themes ship
wallanim set NAME        play it as the background (part of a name is enough)
wallanim theme NAME      play it and recolor the desktop to match
wallanim next            play your next video
wallanim pause | resume
wallanim remove NAME     delete one of your downloads and its theme
```

Set `WALLANIM_DIR` to keep videos somewhere other than `~/Videos/wallpapers`.

## Known limits

- **Every monitor shows the same video.** Omarchy's background engine has no per-monitor
  setting.
- **Downloads depend on Wallpaper Animator's current file locations.** If those change,
  *Paste link* stops working, but videos you already saved keep playing.
- **Generated themes are dark.** Aether's default palettes are dark ones. Switch back to
  any other theme from Omarchy's menu, or with `omarchy theme set <name>`.
- **Video uses more power than a still image.** Omarchy pauses the video when a fullscreen
  window covers it, and middle-click on the icon pauses it by hand.

## Notes

This is an unofficial community plugin. It isn't affiliated with or endorsed by Omarchy,
Basecamp/37signals, or the makers of Wallpaper Animator. It only downloads wallpapers you
pick through the app's own share links, and none are included in this repo.

## License

MIT
