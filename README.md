# RM Ped Scale — The Tailor's Measure

**Author:** [RedMorrow](https://redmorrow.com/) · **Version:** 1.0.0

<p align="center">
  <a href="https://www.youtube.com/watch?v=aY69V2XGmKg">
    <img src="https://redmorrow.com/img/1280/2e83411be0c091d36a599b8384c582240a2216af.webp.webp" alt="RM Ped Scale - watch the showcase video" width="100%">
  </a>
</p>

<p align="center">
  <a href="https://www.youtube.com/watch?v=aY69V2XGmKg"><b>▶ Watch the showcase video on YouTube</b></a>
  &nbsp;·&nbsp;
  <a href="https://redmorrow.com/products/redm-ped-scale"><b>Escrow version on redmorrow.com</b></a>
</p>

Character stature for RedM. Players step into a fitting, slide a tailor's tape
and watch their character grow taller or shorter live, framed by a full-body
camera with a measuring rule drawn beside them. The result is saved per
character and every player on the server sees it.

Built on RedM's own ped-scale native, `SetPedScale` (`0x25ACFC650B65C538`) —
no streamed assets, no animal-ped tricks, no database.

- **Frameworks:** VORP, RSG, RedEM:RP and standalone (auto-detected)
- **Persistence:** server resource KVP, one entry per character
- **Sync:** plain net events — works with or without OneSync
- **UI:** React (Vite build in `web/dist`), RDR2 catalogue style matching the other RedMorrow menus
- **Languages:** English, Español, Français, Deutsch, Português

---

## Install

1. Download the latest version (**Code → Download ZIP**, or the **Releases** page),
   unzip it and put the folder in your resources folder. Name the folder
   exactly `rm_pedscale` (a GitHub ZIP unpacks as `rm_pedscale-main`).
2. Add to `server.cfg` **after** your framework core:

   ```cfg
   ensure rm_pedscale
   add_ace group.admin rm_pedscale.staff allow
   ```
3. Restart the server. The console prints one line when it is ready:

   ```
   [rm_pedscale] ready - framework vorp, player range 0.88-1.12, 0 characters in the ledger
   ```

| Framework   | What it needs                         | Character id used for saving |
|-------------|---------------------------------------|------------------------------|
| VORP        | `vorp_core` (and `vorp_character`)    | `charIdentifier`             |
| RSG         | `rsg-core` (`ox_lib` for notifications, optional) | `citizenid`      |
| RedEM:RP    | `redem_roleplay`                      | identifier + active charid   |
| Standalone  | nothing                               | Rockstar `license:`          |

`Settings.Framework = 'auto'` checks `vorp_core` → `rsg-core` → `redem_roleplay`
and falls back to standalone. Force one if you run more than one core.

---

## Using it

- **`/pedscale`** opens the fitting (command name in `config.lua`).
- **Drag the tape** under the red needle, click the red **◄ ►** arrows,
  scroll over the tape, or press **← →** anywhere (Shift = four steps).
- **Common fittings** jump to set statures (Slight → Towering): **↑ ↓** to
  choose, **Enter** or a click to try one on. A red dot marks the one worn now.
- **Drag anywhere on the scene** to turn your character, **scroll** to step
  the camera closer or further.
- **Take the measure** (the red bar, or **Enter** on it) saves. The **back
  arrow** / **Backspace** reverts to what you wore when you came in. The
  **×** / **Esc** closes without saving.
- The height readout switches between **ft · in** and **cm**; the choice is
  remembered on that player's machine.

Heights are shown from `Settings.Stature.baseCm` (180 cm male / 170 cm female
at ×1.00). They only change the numbers on screen — the scale itself is the
multiplier.

---

## Configuration (`config.lua`)

| Setting | What it does |
|---|---|
| `Stature.min / max` | Range players may pick for themselves (default 0.88–1.12). |
| `Stature.staffMin / staffMax` | Wider range for staff fittings and staff commands (0.30–2.50). |
| `Stature.step` | Resolution of the tape and steppers (0.005 ≈ 0.9 cm). |
| `Presets` | One-click statures; labels live in `locales/*.lua` → `presets`. |
| `Access.mode` | `everyone`, `ace` (`rm_pedscale.use`), `job` (name = min grade) or `staff`. |
| `StaffAce`, `StaffGroups` | Who counts as staff (ace, or framework group / permission). |
| `Posts` | Tailor posts with blip + hold-E prompt (off by default, see below). |
| `Fee` | Cash charged when a *new* stature is saved (VORP / RSG / RedEM:RP). |
| `Cooldown` | Seconds between saved changes (staff exempt). |
| `Fitting` | Camera on/off, FOV, distance, on-screen ruler, hide HUD. |
| `Notify` | `auto`, `ui` (built-in toast, same style as the panel), `vorp`, `rsg`, `redemrp`, `custom`. |
| `Integrations.vorpSkinScale` | Keep `vorp_character` in agreement (see below). Leave on with VORP. |
| `Sync.interval` | How often other players' statures are re-checked (ms). |

Everything a client sends is clamped again on the server, so a player can never
leave their range, and the fee and cooldown are enforced server-side.

### Tailor posts

Posts put a blip on the map and a native hold-to-use prompt at each spot. The
default list holds the six clothing stores (Valentine, Blackwater, Rhodes,
Saint Denis, Strawberry, Tumbleweed). They ship **disabled** because many
clothing scripts — `vorp_character` included — already have a prompt on those
same doors, and two prompts on one spot fight each other.

To use them: stand a few steps away from the clothing prompt, type
**`/scalepost`** (staff), copy the line it prints in F8 into `Settings.Posts.list`,
then set `Settings.Posts.enabled = true`. `Settings.Posts.required = true` turns
the command off for players so the tailor is the only way in.

---

## VORP: how it gets along with vorp_character

`vorp_character` stores a height (`Scale`) in each character's skin and
re-applies it to your ped **every second**. Left alone, that would snap your
character back to the creator height once a second.

With `Integrations.vorpSkinScale = true` (default), saving a stature here also
writes it into that skin, so both scripts apply the same value:

- It only happens when a player **saves** a stature (or staff set one) — a
  character that never visits the tailor keeps its creator height untouched.
- The fitting opens at the height the character currently has, creator height
  included.
- `vorp_character` saves its whole cached skin and outfit when it receives the
  update, so it is only sent once the character is fully in session
  (`IsInSession`, screen faded in, a short settle delay) — never during
  character selection.

While the fitting is open, your own ped is re-applied every frame, so the
preview holds even while `vorp_character`'s once-a-second loop runs.

---

## Staff commands

| Command | Example | |
|---|---|---|
| `/scaleset <id> <value>` | `/scaleset 3 1.06` · `/scaleset 3 185` · `/scaleset 3 6'1` | Multiplier, centimetres or feet'inches. Staff range applies. |
| `/scalereset <id>` | `/scalereset 3` | Back to as born (removes the ledger entry). |
| `/scalepost` | | Prints a ready-to-paste tailor post entry for where you stand. |

`scaleset` and `scalereset` also work from the server console (without the slash).

---

## Exports

**Server**

```lua
exports.rm_pedscale:SetStature(src, 1.06)   -- true, applied (staff range, saved)
exports.rm_pedscale:GetStature(src)         -- 1.06 (1.0 when natural)
exports.rm_pedscale:GetStatureCm(src)       -- 190.8
exports.rm_pedscale:ClearStature(src)       -- back to as born
```

**Client**

```lua
exports.rm_pedscale:OpenFitting()
exports.rm_pedscale:CloseFitting()
exports.rm_pedscale:IsFittingOpen()          -- boolean
exports.rm_pedscale:GetStature(serverId?)    -- your own when omitted
exports.rm_pedscale:GetStatureCm(serverId?)
```

**Client event:** `rm_pedscale:statureChanged (scale)` fires when your own
stature changes.

---

## Translating

Copy `locales/en.lua` to `locales/xx.lua`, rename the table to
`RMScale.Phrases.xx`, translate the right-hand side and set
`Settings.Language = 'xx'`. One file covers the notifications, the prompt, the
blip and the entire fitting panel. Missing lines fall back to English.

---

## Building the UI

The built UI is already included in `web/dist`, so servers don't need to build
anything. You only need this if you change `web/src`:

```bash
cd web
npm install
npm run build
```

`npm run dev` opens the panel in a desktop browser with a stand-in for the
game, so it can be styled without launching RedM.

---

## Contributing

Bug reports, translations and pull requests are welcome. Open an issue first
for bigger changes. New languages go in `locales/` (copy `en.lua`).

---

## Good to know

- `SetPedScale` is uniform: it scales the whole body, height and build together.
- Scaling is visual. Hitboxes, collision and animations follow the game's own
  handling of a scaled ped; very large staff values (beyond about ±20 %) make
  feet slide and hands miss door handles.
- Statures are per character, not per player account.

---

## License

You may use this resource on your server, edit it, and share it for free
(keep `LICENSE.md` and the RedMorrow credit). Selling or reselling it,
original or modified, is not allowed. Full terms in `LICENSE.md`.

© 2026 [RedMorrow](https://redmorrow.com/). All rights reserved.
