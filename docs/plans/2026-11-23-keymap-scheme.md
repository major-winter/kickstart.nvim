# Keymap Scheme Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every leader keymap goes through a helper that enforces declared groups, a top-level whitelist and no duplicates, with the layout from the spec.

**Architecture:** `lua/config/keys.lua` owns the group table and the `map`/`top` functions; plugin files keep their maps but call the helper. which-key's group spec is generated from the same table. A headless Lua test asserts the final layout.

**Tech Stack:** Neovim 0.12, Lua, which-key, vim.pack.

**Spec:** `docs/specs/2026-11-23-keymap-scheme-design.md`

## Global Constraints

- Style per `.stylua.toml`: 2 spaces, single quotes, no call parens for single string/table args, 160 cols.
- Descriptions: plain verb phrase, no `[X]` brackets (e.g. `Stage hunk`).
- Top-level leader whitelist: `<leader>`, `/`, `?`, `e`, `j`, `J`, `1`, `2`, `3`, `4`, `p`.
- Non-leader maps (`gr*`, `[x`/`]x`, `<C-…>`, `<S-…>`, F-keys) keep `vim.keymap.set`.
- Do not commit: the working tree already has the user's own uncommitted edits in `git.lua` and `lsp.lua`. Leave all commits to the user.

## Review Focus

- Buffer-local leader maps (gitsigns, LSP `th`) must not be reported as duplicates of each other across buffers — duplicate tracking covers global maps only.
- The same lhs in different modes (`<leader>hs` in `n` and `v`) is not a duplicate.
- `keys.map` with an undeclared group must fail loudly at startup, not silently skip.
- Re-sourcing a plugin file (`:source %`) re-registers maps; acceptable to warn, must not error.
- which-key groups must show for visual-mode maps (`h`, `s` have `v` maps).

---

### Task 1: The helper and its test

**Files:**
- Create: `lua/config/keys.lua`
- Create: `tests/keys_test.lua`
- Modify: `init.lua` (no change needed if modules `require` it lazily — verify)
- Modify: `~/.claude/skills/neovim-config/scripts/check.sh` (treat `keys:` messages as failure)

**Interfaces:**
- Produces:
  - `M.groups: table<string, { key: string, name: string }>` with ids `search=s Search`, `git=g Git`, `hunk=h Git hunk`, `code=c Code`, `diag=x Diagnostics & lists`, `debug=d Debug`, `toggle=t Toggle`, `marks=m Marks`, `window=w Window`, `buffer=b Buffer`, `tab=<Tab> Tab`, `session=S Session`.
  - `M.map(group: string, key: string, rhs: string|function, desc: string, opts?: { mode?: string|string[], buffer?: integer, expr?: boolean, silent?: boolean })` — sets `'<leader>' .. groups[group].key .. key`; `error('keys: unknown group ' .. group)` if undeclared.
  - `M.top(key, rhs, desc, opts?)` — same opts; `error('keys: <leader>' .. key .. ' is not a top-level key')` if not whitelisted.
  - `M.which_key_spec(): table` — list of `{ '<leader>' .. key, group = name, mode = { 'n', 'v' } }` for every group.
  - On a second global (no `buffer`) binding of the same mode+lhs through the helper: `vim.notify('keys: duplicate ' .. mode .. ' ' .. lhs, vim.log.levels.WARN)`.

- [ ] **Step 1: Write `tests/keys_test.lua`** — runs after full startup; on any failed `assert`, print the error and `vim.cmd 'cquit 1'`, else `qa`. Assertions:
  - `pcall(keys.map, 'nope', 'x', '', 'x')` returns `false`.
  - `pcall(keys.top, 'z', '', 'x')` returns `false`.
  - every entry of `keys.which_key_spec()` has a `group` string.
  - Layout (final state, fails until Tasks 2–3): `maparg` non-empty for n-mode `<leader>cf`, `<leader>xd`, `<leader>ma`, `<leader>mm`, `<leader>1`, `<leader>gd`; empty for `<leader>f`, `<leader>q`, `<leader>a`, `<leader>cd`, `<leader>sd`, `<C-e>`; `grd` empty in an LSP buffer is not checked (needs a server).
  - No leader map description contains `[`: iterate `vim.api.nvim_get_keymap(m)` for `n`, `v`, filter `lhs` starting with the leader (space), assert `not desc:find '%['`.
  - No global leader lhs outside a declared group or whitelist.
  - `vim.fn.execute 'messages'` contains no `keys:`.
- [ ] **Step 2: Run** `nvim --headless -c 'luafile tests/keys_test.lua'` → FAIL (`module 'config.keys' not found`).
- [ ] **Step 3: Implement `lua/config/keys.lua`** per Interfaces; duplicate registry is a module-local `seen[mode .. lhs] = true`.
- [ ] **Step 4: Generate which-key spec** in `lua/plugins/ui.lua`: `spec = vim.list_extend(require('config.keys').which_key_spec(), { { 'gr', group = 'LSP actions' } })`; move `<leader>?` to `keys.top('?', …, 'Buffer-local keymaps')`.
- [ ] **Step 5: check.sh** — add `|keys:` to the failure grep pattern.
- [ ] **Step 6: Run** the test → only layout/bracket assertions fail; `check.sh` → startup ok.

### Task 2: Migrate core, search, code and LSP maps

**Files:**
- Modify: `lua/config/keymaps.lua` — `w`, `b`, `<Tab>`, `t` maps via `keys.map`; `<leader>p` via `keys.top('p', …, { mode = 'x' })`; delete `<leader>q`; `<leader>cd` → `keys.map('diag', 'd', vim.diagnostic.open_float, 'Line diagnostics')`.
- Modify: `lua/plugins/telescope.lua` — `s` maps via `keys.map('search', …)` (keep `mode = { 'n', 'v' }` on `sw`); delete `sd`; `<leader><leader>` and `<leader>/` via `keys.top`; `<leader>gc`/`gB` → `keys.map('git', …)`.
- Modify: `lua/plugins/lsp.lua` — delete `grd`, `<leader>ca`, `<leader>cr`; `<leader>th` → `keys.map('toggle', 'h', …, { buffer = buf })`. Touch only these lines (file has the user's uncommitted edits).
- Modify: `lua/plugins/format.lua` — `<leader>f` → `keys.map('code', 'f', …, { mode = { 'n', 'v' } })`; `cl` via `keys.map('code', 'l', …)`.

- [ ] **Step 1:** Make the edits above; descriptions as plain verb phrases.
- [ ] **Step 2: Run** `tests/keys_test.lua` → `cf`, `xd`, `f`/`q`/`cd`/`sd` assertions pass; `m*`, `gd` still fail.
- [ ] **Step 3: Run** `check.sh` → startup ok, stylua ok.

### Task 3: Migrate git, navigation, debug, session, markdown

**Files:**
- Modify: `lua/plugins/git.lua` — hunk maps → `keys.map('hunk', …, { buffer = bufnr, mode = … })` minus `hd`/`hD`; `hd`/`hD` become `keys.map('git', 'd'|'D', …, { buffer = bufnr })`; delete global `<leader>gd` (Gdiffsplit); remaining `g` maps via `keys.map('git', …)`; `tw`/`tc` via `keys.map('toggle', …, { buffer = bufnr })`. Touch only keymap lines (uncommitted user edits).
- Modify: `lua/plugins/navigation.lua` — `<leader>a` → `keys.map('marks', 'a', …)`, `<C-e>` → `keys.map('marks', 'm', …)`, `1`–`4`/`e`/`j`/`J` via `keys.top` (flash keeps `mode = { 'n', 'x', 'o' }`), `x*` via `keys.map('diag', …)`.
- Modify: `lua/plugins/debug.lua` — `<leader>d*` via `keys.map('debug', …)`; F-keys unchanged.
- Modify: `lua/plugins/session.lua`, `lua/plugins/markdown.lua` — via `keys.map('session'|'toggle', …)`.

- [ ] **Step 1:** Make the edits above.
- [ ] **Step 2: Run** `nvim --headless -c 'luafile tests/keys_test.lua'` → all assertions pass. Note `<leader>gd` is buffer-local (gitsigns attach): the test opens a tracked file (`init.lua`) and waits for `vim.b.gitsigns_status_dict` before checking it.
- [ ] **Step 3: Run** `check.sh` → startup ok, stylua ok.
- [ ] **Step 4:** `grep -rn "'<leader>" lua | grep -v keys.lua` → no `vim.keymap.set` with a leader lhs remains (only `keys.map`/`keys.top` calls).

### Task 4: Teach the skill

**Files:**
- Modify: `~/.claude/skills/neovim-config/SKILL.md` — Conventions: replace the leader-groups bullet with: leader maps go through `require('config.keys')` (`map(group, key, rhs, desc, opts)` / `top`), groups are declared only in `keys.groups`, adding a group = one entry there, descriptions are plain verb phrases; the test `nvim --headless -c 'luafile tests/keys_test.lua'` must pass after keymap changes.

- [ ] **Step 1:** Edit the section.
- [ ] **Step 2:** Re-read the section against `keys.lua` — names and signature match.
