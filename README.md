# xmake_repo_sard

Personal [xmake](https://xmake.io) package repository.

## Packages

- `commonlibsse-ng`: [alandtse/CommonLibVR (ng)](https://github.com/alandtse/CommonLibVR/tree/ng) — static lib + `@commonlibsse-ng/plugin` rule
- `commonlib-shared`: [libxse/commonlib-shared](https://github.com/libxse/commonlib-shared) — REX library, pulled in by `commonlibsse-ng` v17.0.0 or later
- `serde_hkx_ffi`: [serde-hkx](https://github.com/SARDONYX-sard/serde-hkx) C FFI static lib (built with `cargo`; Rust toolchain required)
- `skse-menu-framework`: [SKSE Menu Framework 3](https://github.com/QTR-Modding/SKSE-Menu-Framework-3) API header (`SKSEMenuFramework.h`)

All packages use git sources, so a tag alias, a branch name or **any commit sha** can be passed as the version. A sha only selects the sources: if upstream changes its build options or dependencies, the recipe here has to follow.

## Usage

```lua
add_repositories("sard-repo https://github.com/SARDONYX-sard/xmake_repo_sard.git main")

add_requires("commonlibsse-ng v22.7.0")
-- Any commit sha / branch of alandtse/CommonLibVR can be used as the version:
-- add_requires("commonlibsse-ng 2893e6b72fb5682dd462582dfdbdba4b832e8156")
-- add_requires("commonlibsse-ng ng")
add_requires("serde_hkx_ffi 2.0.0") -- or a commit sha
add_requires("skse-menu-framework 2026.10.31") -- or a commit sha

target("my_plugin", function ()
    add_packages("commonlibsse-ng", "serde_hkx_ffi")
    add_rules("@commonlibsse-ng/plugin", {
        name = "my_plugin",
        author = "me",
        description = "My SKSE plugin",
    })
    add_files("src/**.cpp")
end)
```

### commonlibsse-ng configs

`skyrim_se`, `skyrim_ae`, `skyrim_vr` (default: true), `rex_ini`, `rex_json`, `rex_toml`, `rex_random`, `skse_xbyak` (default: false), `skse_patch_safety` (default: true)

```lua
add_requires("commonlibsse-ng v22.7.0", { configs = { skyrim_vr = false, rex_toml = true } })
```

v17.0.0 moved REX to `commonlib-shared` and renamed its build options. The recipe picks the right layout from a tag,
but it cannot tell how old a commit sha is and assumes v17.0.0 or later. For an older sha, add `commonlib_shared = false`:

```lua
add_requires("commonlibsse-ng 47fdd271887ae41b3e1d78ddbf1368c73a6070a9", { configs = { commonlib_shared = false } })
```

Since v17.0.0 `rex_json` brings in `glaze` instead of `nlohmann_json`. Require `nlohmann_json` yourself if your plugin uses it.

### Local development

```sh
xmake repo -a sard-repo D:/Programming/cpp/xmake_repo_sard   # or point add_repositories() at a local path
xmake require -f -v commonlibsse-ng                          # force reinstall
```

## Adding a version

Add a `tag -> commit sha` entry with `add_versions()` in `packages/<x>/<name>/xmake.lua`.
