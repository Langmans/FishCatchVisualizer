---@meta
-- OAP Debug's global table, as far as the addon calls it (Core\Debug.lua). Every call catches
-- its own errors. From its in-game Developer usage page.

---@class OAPDebugApi
---@field Register fun(name: string, opts: { title: string?, folder: string?, icon: (string|number)? }): string
---@field Log fun(source: string, msg: string, level: "error"|"warn"|"info"|"debug", ...: any)
---@field Count fun(source: string, name: string, n: number?)

---_DebugLog's global (a window of log tabs, /dl); nil when it is not loaded.
---@class DebugLogApi
---@field DebugLog fun(tab: string, format: string, ...: string) adds a line to the tab, made on first use

---@type DebugLogApi?
DLAPI = nil
