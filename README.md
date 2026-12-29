# polar-shell

Wayland-native desktop shell built with Quickshell and tailored for Hyprland.

<div align="center">

https://github.com/user-attachments/assets/d92dfe3f-ec85-40c0-98b7-2754c2c8589f

</div>

## Table of Contents

- [Dependencies](#dependencies)
- [Installation](#installation)
- [Usage](#usage)
    - [Sound settings](#sound-settings)
    - [Display settings](#display-settings)
    - [Hyprland Keybinds (IPC)](#hyprland-keybinds-ipc)
- [Detailed description](#detailed-description)
    - [Dynamic theme](#dynamic-theme)
- [Links](#links)

## Dependencies

Ensure you have the following packages installed on your system to make
everything work as intended:

- **Core:** `quickshell`
- **Display settings** use Python 3 and a Lua-configured Hyprland session with `hyprctl eval`.
- **Stereo equalizer** requires Python 3.10+, PipeWire with `pw-cli` and the filter-chain module, and WirePlumber with smart filter support.
- **Capture service:** `wf-recorder`, `ffmpeg`, `jq`
- **Calendar:** `gcalcli` (Requires Google OAuth configuration)
- **Brightness control:** `ddcutil`
- **Widgets:** `ddcutil`, `hyprpicker`

## Installation

1. Clone the repository to your local machine:
    ```bash
    git clone [https://github.com/Martan03/polar-shell.git](https://github.com/Martan03/polar-shell.git)
    cd polar-shell
    ```
2. Link or copy the `quickshell` configuration directory to the config path.
   (symlinking ensures live updates on after git pull):
    ```bash
    ln -s $(pwd)/quickshell ~/.config/quickshell
    ```
3. Authenticate Google Calendar (Optional, for the Calendar widget):

    > Follow the `gcalcli` instructions to setup OAuth.

    ```bash
    gcalcli agenda
    ```

## Usage

Start the shell by running `quickshell` in your terminal, or add it to your
`hyprland.lua` to launch on startup:

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("quickshell")
)
```

### Sound settings

Open the right-hand tray pill, click the gear and select **Sound**. Choose
an output and enable the equalizer. Try **Bass boost**, **Warm**, **Vocals**,
**Bright** or **Vivid**. **Flat** resets all five bands to zero. **Custom**
recalls your last hand-edited curve for this output.

Drag a point up or down to adjust its gain from −12 to +12 dB. Double-click
to reset one band. You can also tab between points and use the up and down
arrow keys to adjust a band or Space to reset it.

The shell stores gains, the custom curve and EQ switch state in `quickshell.conf`
by PipeWire sink name. Ports sharing a sink share a profile. WirePlumber
handles default output selection and volume. Turning EQ off preserves the
curve and sets all live gains to zero. The stereo filter stays connected
until you change outputs or exit the shell so media can keep playing.

### Display settings

Open the gear in Control Center and choose **Displays**. Select a screen in
the preview or the output menu. Drag it next to another screen or enter
exact X and Y coordinates in logical pixels. The preview accounts for the
existing scale and rotation. Use the refresh button after connecting or
disconnecting displays.

Choose a resolution and refresh rate from the modes reported by the display.
**Reset** discards edits. **Apply** tries the layout for 15 seconds. Select
**Keep** to save it. Reverting, leaving the page or letting the timer expire
restores the previous layout.

Polar stores the last confirmed layout in `$XDG_CONFIG_HOME/polar-shell/displays.json`
(default `~/.config/polar-shell/displays.json`). At shell startup it restores
the layout only for matching displays, connectors, scales and rotations.
Your Hyprland configuration stays untouched. A Hyprland configuration
reload can reapply its own monitor rules. The editor supports active,
non-mirrored displays.

### Hyprland Keybinds (IPC)

`polar-shell` exposes global states via Quickshell's IPC handler. This is the
supported list:

- `togglePowermenu`: Shows/hides the power menu

You can trigger them by adding this to you `hyprland.lua` file, for example:

```lua
hl.bind(mainMod .. " + ESCAPE", hl.dsp.exec_cmd("qs ipc call myshell togglePowermenu"))
```

## Detailed description

> [!NOTE]
> To make your experience identical to mine, you can consider using my
> [dotfiles](https://github.com/Martan03/dotfiles) as well.

When using `waybar`, I felt limited. For that reason I decided to leverage the
power of QML and build my own solution. My focus for `polar-shell` is:

- **Design cohesion:** Match design across everything.
- **Usefulness:** Simplify my Hyprland experience and make it better.

`polar-shell` will constantly evolve based on my needs. My plan is to create
quickshell alternatives for other programs I use, such as `rofi` for creating
custom menus - currently I use it for wallpaper picker and clipboard history.

### Dynamic theme

To change the theme colors, you can edit
`quickshell/Services/GecolColors.qml` file to have custom colors. Personally
I use [`gecol`](https://github.com/Martan03/gecol) for this (created by me).
You can consider setting it up in order to have the same dynamic colors based
wallpaper.

You can checkout my [dotfiles](https://github.com/Martan03/dotfiles), where
I have the [`gecol`](https://github.com/Martan03/gecol) configuration.

## Links

- **Author:** [Martan03](https://github.com/Martan03)
- **GitHub repository:** [quickshell](https://github.com/Martan03/polar-shell)
- **Author website:** [martan03.github.io](https://martan03.github.io)
