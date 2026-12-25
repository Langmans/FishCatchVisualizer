# Development

```
.lua\bin\lua.exe tests\check.lua          lint, then the tests with the coverage check
.lua\bin\lua.exe tests\check.lua test     the tests (extra arguments go to busted)
.lua\bin\lua.exe tests\check.lua format   StyLua
```

`tests\setup-lua.ps1` installs Lua 5.1, busted, luacov and StyLua into `.lua\`. The tests run the
addon in a simulated WoW: Forever client (`tests\wow.lua`) with the real Ace3; LibEditMode is
replaced there by a stand-in with the same calls, since the client has no Edit Mode. Both line
coverage and WoW Lua LS type coverage must be 100%.
