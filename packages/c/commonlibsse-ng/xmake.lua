-- CommonLibSSE-NG (alandtse/CommonLibVR `ng` branch)
--
-- Usage:
--   add_repositories("sard-repo https://github.com/SARDONYX-sard/xmake_repo_sard.git main")
--   add_requires("commonlibsse-ng v22.7.0")                                  -- tag
--   add_requires("commonlibsse-ng 2893e6b72fb5682dd462582dfdbdba4b832e8156") -- any commit sha
--   add_requires("commonlibsse-ng ng")                                       -- branch head
--
-- A commit sha older than v17.0.0 also needs `commonlib_shared = false`:
--   add_requires("commonlibsse-ng 47fdd271887ae41b3e1d78ddbf1368c73a6070a9", { configs = { commonlib_shared = false } })
--
--   target("my_plugin", function ()
--       add_packages("commonlibsse-ng")
--       add_rules("@commonlibsse-ng/plugin", { name = "my_plugin", author = "me", description = "..." })
--   end)
package("commonlibsse-ng")
    set_homepage("https://github.com/alandtse/CommonLibVR/tree/ng")
    set_description("A reverse engineered library for Skyrim Special Edition, Anniversary Edition and VR.")
    set_license("GPL-3.0-or-later")

    -- Git source: any tag / branch / commit sha can be passed as the version.
    add_urls("https://github.com/alandtse/CommonLibVR.git")

    -- tag -> commit sha
    add_versions("v22.7.0", "2893e6b72fb5682dd462582dfdbdba4b832e8156")
    add_versions("v9.3.0", "f82241e5daabfaadace7706bea14a202a7916e9c")
    add_versions("v8.4.0", "adb3e2c4dff61d151370a6777ed9e77f8e005c62")

    add_configs("skyrim_se", { description = "Enable runtime support for Skyrim SE", default = true, type = "boolean" })
    add_configs("skyrim_ae", { description = "Enable runtime support for Skyrim AE", default = true, type = "boolean" })
    add_configs("skyrim_vr", { description = "Enable runtime support for Skyrim VR", default = true, type = "boolean" })
    add_configs("rex_ini", { description = "Enable ini config support for REX", default = false, type = "boolean" })
    add_configs("rex_json", { description = "Enable json config support for REX", default = false, type = "boolean" })
    add_configs("rex_toml", { description = "Enable toml config support for REX", default = false, type = "boolean" })
    add_configs("rex_random", { description = "Enable REX::TRandom support (v17.0.0 or later)", default = false, type = "boolean" })
    add_configs("commonlib_shared", { description = "Whether the sources use commonlib-shared (v17.0.0 or later). Detected from a tag; assumed for a commit sha or branch", default = nil, type = "boolean" })
    add_configs("skse_xbyak", { description = "Enable trampoline support for Xbyak", default = false, type = "boolean" })
    add_configs("skse_patch_safety", { description = "Enable trampoline patch-site diagnostics", default = true, type = "boolean" })

    add_syslinks("advapi32", "bcrypt", "d3d11", "d3dcompiler", "dbghelp", "dxgi", "ole32", "shell32", "user32", "version", "ws2_32")

    -- Public flags (mirrors `{ public = true }` flags of the upstream xmake.lua)
    -- NOTE: clang-cl specific flags (-fms-compatibility etc.) are not exported here because
    -- tool-prefixed package flags are checked against cl and ignored with a warning.
    add_cxxflags("/EHsc", "/permissive-", "/Zc:preprocessor")

    on_load("windows|x64", function (package)
        -- v17.0.0 moved REX to commonlib-shared and renamed the `rex_*` options to `commonlib_*`.
        -- The sources are not downloaded yet, so a commit sha cannot be inspected here (on_install checks it).
        local shared = package:config("commonlib_shared")
        if shared == nil then
            local version = package:version()
            shared = not version or version:ge("17.0.0")
        end
        package:data_set("commonlib_shared", shared)

        -- NOTE: Keep these in sync with `add_requires` of the upstream xmake.lua,
        -- otherwise the inner build resolves a different package instance.
        package:add("deps", "directxmath 2024.02")
        package:add("deps", "directxtk 24.2.0")
        package:add("deps", "spdlog v1.16.0", { configs = { header_only = false, wchar = true, std_format = true } })

        local defines = {
            skyrim_se = "ENABLE_SKYRIM_SE=1",
            skyrim_ae = "ENABLE_SKYRIM_AE=1",
            skyrim_vr = "ENABLE_SKYRIM_VR=1",
            rex_ini = shared and "COMMONLIB_OPTION_INI=1" or "REX_OPTION_INI=1",
            rex_json = shared and "COMMONLIB_OPTION_JSON=1" or "REX_OPTION_JSON=1",
            rex_toml = shared and "COMMONLIB_OPTION_TOML=1" or "REX_OPTION_TOML=1",
            rex_random = shared and "COMMONLIB_OPTION_RANDOM=1" or nil,
            skse_xbyak = "SKSE_SUPPORT_XBYAK=1",
            skse_patch_safety = "SKSE_SUPPORT_PATCH_SAFETY=1",
        }
        for name, define in pairs(defines) do
            if package:config(name) then
                package:add("defines", define)
            end
        end

        local runtimes = 0
        for _, name in ipairs({ "skyrim_se", "skyrim_ae", "skyrim_vr" }) do
            if package:config(name) then
                runtimes = runtimes + 1
            end
        end
        if runtimes == 0 then
            raise("commonlibsse-ng: at least one of skyrim_se/skyrim_ae/skyrim_vr must be enabled.")
        elseif runtimes > 1 then
            package:add("defines", "HAS_SKYRIM_MULTI_TARGETING=1")
        end

        if package:config("skyrim_vr") then
            package:add("deps", "rapidcsv v8.92")
        end
        if shared then
            package:add("deps", "commonlib-shared 2026.11.16", { configs = {
                ini = package:config("rex_ini"),
                json = package:config("rex_json"),
                toml = package:config("rex_toml"),
                random = package:config("rex_random"),
            } })
        else
            if package:config("rex_random") then
                raise("commonlibsse-ng: rex_random needs v17.0.0 or later.")
            end
            if package:config("rex_ini") then
                package:add("deps", "simpleini v4.25")
            end
            if package:config("rex_json") then
                package:add("deps", "nlohmann_json v3.12.0")
            end
            if package:config("rex_toml") then
                package:add("deps", "toml11 v4.4.0")
            end
        end
        if package:config("skse_xbyak") then
            package:add("deps", "xbyak v7.06")
        end
    end)

    on_install("windows|x64", function (package)
        local shared = package:data("commonlib_shared")
        local source_shared = io.readfile("xmake.lua"):find([[option("commonlib_ini"]], 1, true) ~= nil
        if shared ~= source_shared then
            raise("commonlibsse-ng: %s is %s v17.0.0. Add `commonlib_shared = %s` to the configs of add_requires().",
                package:version_str(), source_shared and "not older than" or "older than", source_shared)
        end

        -- Upstream auto-fetches a prebuilt lib in CI (GITHUB_ACTIONS) and turns the target into
        -- a phony one, which would make `xmake install` produce no library. Always build from source.
        io.replace("xmake.lua",
            [[if not (os.getenv("GITHUB_ACTIONS") or os.getenv("COMMONLIB_PREBUILT")) then]],
            [[if true then]],
            { plain = true })

        if package:config("skyrim_vr") and not os.isdir("extern/openvr/headers") then
            raise("commonlibsse-ng: extern/openvr submodule is missing (required by skyrim_vr).")
        end

        local configs = { tests = false }
        for _, name in ipairs({ "skyrim_se", "skyrim_ae", "skyrim_vr", "skse_xbyak", "skse_patch_safety" }) do
            configs[name] = package:config(name)
        end
        for _, name in ipairs({ "ini", "json", "toml" }) do
            configs[(shared and "commonlib_" or "rex_") .. name] = package:config("rex_" .. name)
        end
        if shared then
            configs.commonlib_random = package:config("rex_random")
        end
        import("package.tools.xmake").install(package, configs)

        if package:config("skyrim_vr") then
            os.cp("extern/openvr/headers/*.h", package:installdir("include"))
        end

        -- Templates used by `@commonlibsse-ng/plugin` rule.
        os.cp("res/commonlib-plugin.rc.in", package:installdir("res"))
        os.cp("res/commonlibsse-ng-plugin.cpp.in", package:installdir("res"))
    end)

    on_test(function (package)
        assert(package:check_cxxsnippets({ test = [[
            #include <SKSE/SKSE.h>
            void test() {
                SKSE::GetPluginHandle();
            }
        ]] }, { configs = { languages = "c++23" } }))
    end)
