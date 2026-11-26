-- SKSE Menu Framework 3 API header (resources/SKSEMenuFramework.h). Header only.
--
-- Usage:
--   add_requires("skse-menu-framework 2026.10.31")                               -- dated alias
--   add_requires("skse-menu-framework 00b04f209a0f60176a968f0fe0fd14bd65d31073") -- any commit sha
--   add_requires("skse-menu-framework master")                                   -- branch head
package("skse-menu-framework")
    set_kind("library", { headeronly = true })
    set_homepage("https://github.com/QTR-Modding/SKSE-Menu-Framework-3")
    set_description("SKSE Menu Framework 3 API header.")
    set_license("GPL-3.0")

    -- Only the header is needed: skip the (large) submodules.
    add_urls("https://github.com/QTR-Modding/SKSE-Menu-Framework-3.git", { submodules = false })

    -- Upstream has no tags: date of the commit that last touched the header -> commit sha
    add_versions("2026.10.31", "00b04f209a0f60176a968f0fe0fd14bd65d31073")

    on_install("windows|x64", function (package)
        os.cp("resources/SKSEMenuFramework.h", package:installdir("include"))
    end)

    on_test(function (package)
        assert(os.isfile(path.join(package:installdir("include"), "SKSEMenuFramework.h")))
    end)
