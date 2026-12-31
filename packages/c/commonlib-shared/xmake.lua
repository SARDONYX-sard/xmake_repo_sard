-- REX support library that commonlibsse-ng depends on since v17.0.0.
--
-- NOTE: Copy of the package embedded in the upstream commonlibsse-ng xmake.lua. Keep the name, version, configs
-- and install steps the same, so that the inner build of commonlibsse-ng and the plugin share one instance.
-- The REL headers are left out on purpose: they would shadow the multi-runtime REL of commonlibsse-ng.
package("commonlib-shared")
    set_homepage("https://github.com/libxse/commonlib-shared")
    set_description("Shared library for CommonLib projects")
    set_license("GPL-3.0-or-later")

    add_urls("https://github.com/libxse/commonlib-shared.git")
    add_versions("2026.11.16", "def5f6c93db28d20307d8e55a62118fc1c4f0b6c")

    add_configs("ini", { description = "enable REX::INI settings support", default = false, type = "boolean" })
    add_configs("json", { description = "enable REX::JSON settings support", default = false, type = "boolean" })
    add_configs("random", { description = "enable REX::TRandom support", default = false, type = "boolean" })
    add_configs("toml", { description = "enable REX::TOML settings support", default = false, type = "boolean" })

    add_deps("spdlog v1.16.0", { configs = { header_only = false, wchar = true, std_format = true } })

    on_load(function (package)
        if package:config("ini") then
            package:add("deps", "simpleini v4.25")
        end
        if package:config("json") then
            package:add("deps", "glaze v7.0.0")
        end
        if package:config("random") then
            package:add("deps", "xoshiro-cpp 2021.08.04")
        end
        if package:config("toml") then
            package:add("deps", "toml11 v4.4.0")
        end
    end)

    on_install("windows", function (package)
        for _, file in ipairs(os.files("src/REL/*.cpp")) do
            if path.filename(file) ~= "Utility.cpp" then
                os.tryrm(file)
            end
        end
        io.replace("xmake.lua", '"include/(REL/**.h)",', "", { plain = true })

        import("package.tools.xmake").install(package, {
            "--commonlib_ini=" .. (package:config("ini") and "y" or "n"),
            "--commonlib_json=" .. (package:config("json") and "y" or "n"),
            "--commonlib_toml=" .. (package:config("toml") and "y" or "n"),
            "--commonlib_random=" .. (package:config("random") and "y" or "n")
        })
        os.tryrm(path.join(package:installdir("include"), "REL"))
    end)
