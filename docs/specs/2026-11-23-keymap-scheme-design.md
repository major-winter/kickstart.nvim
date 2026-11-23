# Systematic keymap scheme

## Why
Keys are hard to remember (overlapping groups, duplicates, many one-off leader keys), and the layout drifts each time a plugin is added. Goal: a predictable layout that stays consistent as the config evolves.

- **Goals:** each leader group letter means one thing; no duplicate bindings; new maps are forced into a declared group; collisions reported automatically.
- **Non-goals:** remapping Neovim built-ins or non-leader conventions (`gr*` LSP, `[x`/`]x`, `<C-hjkl>`, `<S-h/l>`).
- **Anti-goal:** a central keymap table that splits each plugin across two files.

## Approaches
- A. Tidy in place, rules written down only — cheapest, but drifts again (nothing enforces it).
- B. One central keymap table — whole layout in one file, but every plugin change touches two files.
- **C. Maps stay beside their plugin, through a small helper that enforces groups and detects collisions — chosen.** One-file plugin changes, self-enforcing.

## Layout (approved)
| Key | Group | Contents |
|---|---|---|
| `s` | Search | Telescope pickers (`sd` removed) |
| `g` | Git (file/repo) | status, blame, log, diffview, history, commits, branches; `gd`/`gD` = gitsigns diff vs index / last commit (replaces fugitive `Gdiffsplit`) |
| `h` | Git hunk | hunk-level only (stage, reset, preview, blame line, qf); `hd`/`hD` moved to `g` |
| `c` | Code | `cf` format (was `<leader>f`), `cl` lint; `ca`/`cr` removed (use `gra`/`grn`) |
| `x` | Diagnostics & lists | Trouble lists, `xd` line diagnostic (was `cd`); `<leader>q` removed |
| `d` | Debug | unchanged; F-keys kept for stepping (the one allowed duplicate) |
| `t` | Toggles | all toggles, from any file |
| `m` | Marks (harpoon) | `ma` add (was `<leader>a`), `mm` menu (was `<C-e>`) |
| `w` `b` `<Tab>` `S` | Window, buffer, tab, session | unchanged |

Top-level leader whitelist: `<leader>`, `/`, `?`, `e`, `j`, `J`, `1`–`4`, `p` (visual). Non-leader: `grd` dropped (keep `gd`).

Descriptions: plain verb phrase (`Stage hunk`), no `[X]` brackets; which-key shows the group name.

## Helper: `lua/config/keys.lua`
- `M.groups` — the single declaration of groups: id → `{ key, name }` (e.g. `git = { 'g', 'Git' }`, `hunk = { 'h', 'Git hunk' }`).
- `M.map(group, key, rhs, desc, opts)` → `vim.keymap.set(opts.mode or 'n', '<leader>' .. groups[group].key .. key, rhs, { desc = desc, buffer = opts.buffer, ... })`. Unknown group → error.
- `M.top(key, rhs, desc, opts)` — top-level leader map; key must be in the whitelist, else error.
- Collision check on global (non-buffer) leader maps per mode: a second binding of the same lhs → `vim.notify('keys: duplicate ...', WARN)`.
- which-key groups in `ui.lua` are generated from `M.groups` (no hand-written list).
- Non-leader maps keep using `vim.keymap.set` directly.
- `check.sh` treats `keys:` warnings as failures.

## Left to the builder
Exact group ids, harpoon count for `1`–`4` (cap at 4), wording of descriptions, and updating the neovim-config skill's Conventions section to describe the helper.
