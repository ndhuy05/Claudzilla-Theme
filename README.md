# Claudzilla Theme

A personal look for [claudzilla](https://github.com/HT0710/claudzilla) on top of Claude Code. It uses the opencode color palette everywhere: the Claude Code theme, the status line and the margin panel.

## What it changes

| Part | Change |
| --- | --- |
| Claude Code theme | A custom theme named `opencode`, based on `dark`, with opencode's colors. |
| Status line | Two rows on terminals 125 columns or wider: the path, git changes, model, effort, skill and thinking mark on top, then the meters. Narrower terminals stack the meters on more rows. The meters have solid line bars, full labels (`context`, `cache`, `weekly`) and bars of equal length. Each bar is teal, turns amber at 70% and red at 90%. The cache bar turns amber while the cache cools and gray once it is cold, because a cold cache is routine. Only the git changes stand out on the top row: the path and model are plain text, and the branch, effort and version are gray. The email, time, date, session ID, session name and session time are hidden, and the animations are off. |
| Margin panel | Its fixed colors (labels, faint text, rewind and done marks) use the opencode palette. History's reuse icons are gray and its latest button is peach. It needs claudzilla v1.8.0 or later. |
| History list | Slash commands such as `/effort` are hidden, so the list shows only typed prompts. |
| Your messages | Typed prompts show as plain Claude Code messages instead of folio's prompt cards. |
| Panel rail icons | Material Design icons instead of Codicons. They need a Nerd Font, such as MesloLGS NF. |

## Files

| File | Purpose |
| --- | --- |
| `apply.sh` | Applies everything on this machine. It is also how you update claudzilla. |
| `hud-data.mjs` | A copy of claudzilla v1.8.0's status line data script, which reads the session. It also accepts `"layout": "compact"`. claudzilla v1.9.0 replaced it with `hud.pl`. |
| `hud-filter.pl` | My copy of claudzilla v1.8.0's status line drawing script, `claude/hud/hud-filter.pl`, with the changes above. |
| `theme.json` | The Claude Code theme. |
| `settings.overrides.json` | Selects the theme and points the status line at `hud-data.mjs` and `hud-filter.pl`. |
| `claudzilla.json` | Turns on the compact status line and sets the margin panel colors through claudzilla's `palette` key. |

## Install on a new machine

1. Install claudzilla with the `hud` part, so that it lives at `~/claudzilla`.
2. Clone this repository. Any location works.

   ```bash
   git clone https://github.com/ndhuy05/Claudzilla-Theme.git ~/Claudzilla-Theme
   ```

3. Run the apply script.

   ```bash
   ~/Claudzilla-Theme/apply.sh --yes
   ```

4. Restart Claude Code.

`apply.sh` does the following, in order:

1. It stops before changing anything if claudzilla or its `hud` part is missing.
2. It undoes its prompt card, rail icon and History patches, and the margin panel edit that older versions of this script made, then updates claudzilla to its newest release.
3. It links this folder to `~/.claude/claudzilla-theme`, which is where the status line finds `hud-data.mjs` and `hud-filter.pl`. If you move the folder, run `apply.sh` again.
4. It links `settings.overrides.json` into `~/.claude`. A real file already there is renamed to a `.bak` file first, so nothing is lost.
5. It merges `claudzilla.json` into `~/.claude/claudzilla.json`, keeping the keys that are already there.
6. It runs claudzilla's installer, which merges the settings.
7. It links `theme.json` into `~/.claude/themes` after the installer, because the installer can rebuild that folder.
8. It patches folio in the claudzilla clone so that it stops drawing prompt cards. claudzilla has no setting for this.
9. It patches margin in the clone to use the Material Design rail icons.
10. It patches margin's History list to hide slash commands.

## Font and icons

The panel rail uses the Material Design icon set from Nerd Fonts, the `nf-md` glyphs. Without a Nerd Font they show as `�`.

The terminal font is Cascadia, with MesloLGS NF as the fallback for the icons, so text keeps the Cascadia look. In Windows Terminal, set the font face of each profile under `profiles` in `settings.json`:

```json
"font": { "face": "Cascadia Mono, MesloLGS NF" }
```

Install MesloLGS NF first. Its four `.ttf` files are free from [powerlevel10k-media](https://github.com/romkatv/powerlevel10k-media). Cascadia ships with Windows Terminal.

## Update claudzilla

The prompt card, rail icon and History patches edit tracked files in the claudzilla clone. claudzilla's auto-update holds back any release that changes folio or margin, so run the apply script again from this folder to update:

```bash
./apply.sh --yes
```

The script stops with an error if a patched file holds any edit besides its patch, so it never discards your own changes.

## Change something

- **Status line colors or layout:** edit `hud-filter.pl`. The change shows within a second, with no need to run `apply.sh`.
- **Theme colors:** edit `theme.json`, then restart Claude Code.
- **Margin panel colors:** edit the `palette` key in `claudzilla.json`, run `apply.sh`, then run `/reload-plugins` in Claude Code. claudzilla's `GUIDE.md` lists every key.
- **Settings:** edit `settings.overrides.json` or `claudzilla.json`, then run `apply.sh`.

## Undo

1. Delete `~/.claude/settings.overrides.json`, `~/.claude/themes/opencode.json` and the `~/.claude/claudzilla-theme` link.
2. Remove the `palette` key from `~/.claude/claudzilla.json`.
3. Restore folio and margin: `git -C ~/claudzilla checkout -- plugins/folio/hooks/register.tsx plugins/margin/hooks/kit.tsx plugins/margin/hooks/tab-history.tsx`.
4. Run `~/claudzilla/install.sh`, then restart Claude Code.

## Known limits

- `hud-data.mjs` and `hud-filter.pl` are frozen copies from claudzilla v1.8.0, so the status line does not get later claudzilla fixes or features. Deleting the `statusLine` entry from `settings.overrides.json` and running `apply.sh` brings back claudzilla's own status line.
- If folio changes the code around the prompt card, `apply.sh` fails with `expected 1 prompt card line`, and the cards come back after the next run.
- If margin changes its History code, `apply.sh` fails with `expected 2 History lines`, and slash commands show again.
- With the History patch, 3 of margin's own tests fail, because they check the slash command rows it hides.
- The slash command menu can only color the text of the selected row. Claude Code has no theme setting for a row background.

## License

`hud-data.mjs` and `hud-filter.pl` are derived from claudzilla, which is under the MIT License. Its license is in `LICENSE.claudzilla`.
