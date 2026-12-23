# Lua UI Craft

An agent skill for building cleaner, more robust, and more performant Lua/Luau UIs. It is deliberately engine-neutral: the same reasoning should work for an addon, game HUD, tool window, menu system, or custom widget library.

The skill lives at [`lua-ui-craft/SKILL.md`](lua-ui-craft/SKILL.md). It teaches a practical split between model state, UI state, layout, interaction, and rendering; stable widget identity; explicit input routing; invalidation; list virtualization; and dependency-free tests.

## Included example

[`examples/pure-lua-ui/`](examples/pure-lua-ui/) is a tiny host-independent core. It demonstrates deterministic row layout, half-open hit testing, clamping, press/release pointer capture (disabled controls, changed actions, hide mid-press), and a write cache that makes unchanged frames free, all without a graphics library. Run it with:

```sh
LUA_BIN=lua5.4 ./tests/run.sh
```

The example is intentionally small. It is a contract specimen, not a new UI framework.

## Design stance

The useful abstraction is usually an adapter boundary, not a universal widget toolkit. Keep host-specific calls at the edge, make geometry and interaction pure where practical, and test observable behavior without opening a window. Choose immediate, retained, or hybrid UI based on the screen's change rate and focus requirements—not fashion.

## References and projects learned from

These are worth studying for different reasons. The skill does not copy their code.

- [Lua 5.4 Reference Manual](https://www.lua.org/manual/5.4/manual.html) — language semantics and standard-library contracts.
- [SUIT](https://github.com/vrld/SUIT) — a compact immediate-mode UI with straightforward layout ideas.
- [Slab](https://github.com/flamendless/Slab) — a pure-Lua immediate-mode toolkit for LÖVE with runnable examples and debug tooling.
- [LuaJIT-ImGui](https://github.com/sonoro1234/LuaJIT-ImGui) — a practical FFI binding approach, backend separation, and examples around Dear ImGui.
- [Dear ImGui bindings list](https://github.com/ocornut/imgui/wiki/Bindings) — a useful map of Lua and LuaJIT binding options.
- [FFXI Chronicle](https://github.com/jintawk/ffxi-chronicle) — region-grouped window handles, hit rectangles registered during layout, identity-based focus restore, and placeholder space for delayed content.
- A Windower addon UI guide (Lua 5.1 retained panels; private, not published, so no link) — press/release ownership, request-vs-confirmation feedback, write caching, lifecycle and error boundaries, and fake-renderer leak tests.
- [awesome-love2d](https://github.com/love2d-community/awesome-love2d) — a broad catalog for finding host libraries without pretending one UI model fits every project.

When extending this skill, add every new source that materially changes its guidance here. Keep links close to the claim they support.

## License

MIT. See [LICENSE](LICENSE).
