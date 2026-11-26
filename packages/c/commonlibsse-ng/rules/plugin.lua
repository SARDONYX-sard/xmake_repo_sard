-- Port of upstream `commonlib.plugin` + `commonlibsse-ng.plugin` rules for package usage.
--
-- Usage:
--   target("my_plugin", function ()
--       add_packages("commonlibsse-ng")
--       add_rules("@commonlibsse-ng/plugin", {
--           name = "my_plugin",
--           author = "me",
--           description = "...",
--           -- contact = "...",
--           -- options = { struct_dependent = false, address_library = true, signature_scanning = false },
--       })
--   end)
rule("plugin")
    add_deps("win.sdk.resource")

    -- NOTE: package rules cannot use on_load(), so everything is done in on_config().
    on_config(function (target)
        import("core.project.project")
        import("core.base.semver")

        target:data_set("commonlib.plugin.config", target:extraconf("rules", "@commonlibsse-ng/plugin") or {})
        target:data_set("commonlib.plugin.package", { prefixdir = "Data" })

        local pkg = target:pkg("commonlibsse-ng")
        if not pkg then
            raise("@commonlibsse-ng/plugin: target(%s) requires `add_packages(\"commonlibsse-ng\")`.", target:name())
        end
        local resdir = path.join(pkg:installdir(), "res")

        target:set("arch", "x64")
        target:set("kind", "shared")

        target:set("configdir", target:autogendir())
        target:add("configfiles", path.join(resdir, "commonlib-plugin.rc.in"))
        target:add("configfiles", path.join(resdir, "commonlibsse-ng-plugin.cpp.in"))
        target:add("files", path.join(target:configdir(), "commonlib-plugin.rc"))
        target:add("files", path.join(target:configdir(), "commonlibsse-ng-plugin.cpp"))

        local conf = target:data("commonlib.plugin.config") or {}
        local version = semver.new(target:version() or "0.0.0")
        local project_version = semver.new(project.version() or "0.0.0")

        target:set("configvar", "COMMONLIB_PLUGIN_AUTHOR", conf.author or "")
        target:set("configvar", "COMMONLIB_PLUGIN_CONTACT", conf.contact or "")
        target:set("configvar", "COMMONLIB_PLUGIN_DESCRIPTION", conf.description or "")
        target:set("configvar", "COMMONLIB_PLUGIN_LICENSE", (target:license() or "Unknown") .. " License")
        target:set("configvar", "COMMONLIB_PLUGIN_NAME", conf.name or target:name())
        target:set("configvar", "COMMONLIB_PLUGIN_VERSION", target:version() or "0.0.0")
        target:set("configvar", "COMMONLIB_PLUGIN_VERSION_MAJOR", version:major())
        target:set("configvar", "COMMONLIB_PLUGIN_VERSION_MINOR", version:minor())
        target:set("configvar", "COMMONLIB_PLUGIN_VERSION_PATCH", version:patch())
        target:set("configvar", "COMMONLIB_PROJECT_NAME", project.name() or "")
        target:set("configvar", "COMMONLIB_PROJECT_VERSION", project.version() or "0.0.0")
        target:set("configvar", "COMMONLIB_PROJECT_VERSION_MAJOR", project_version:major())
        target:set("configvar", "COMMONLIB_PROJECT_VERSION_MINOR", project_version:minor())
        target:set("configvar", "COMMONLIB_PROJECT_VERSION_PATCH", project_version:patch())

        local struct_compatibility = "SKSE::StructCompatibility::Independent"
        local runtime_compatibility = "SKSE::VersionIndependence::AddressLibrary"
        local options = conf.options
        if options then
            if options.struct_dependent then
                struct_compatibility = "SKSE::StructCompatibility::Dependent"
            end
            if options.signature_scanning and not options.address_library then
                runtime_compatibility = "SKSE::VersionIndependence::SignatureScanning"
            end
        end
        target:set("configvar", "COMMONLIBSSE_NG_OPTION_STRUCT_COMPATIBILITY", struct_compatibility)
        target:set("configvar", "COMMONLIBSSE_NG_OPTION_RUNTIME_COMPATIBILITY", runtime_compatibility)

        if os.getenv("XSE_TES5_MODS_PATH") then
            target:set("installdir", path.join(os.getenv("XSE_TES5_MODS_PATH"), target:name()))
        elseif os.getenv("XSE_TES5_GAME_PATH") then
            target:set("installdir", path.join(os.getenv("XSE_TES5_GAME_PATH"), "Data"))
        end

        target:add("installfiles", target:targetfile(), { prefixdir = "SKSE/Plugins" })
        target:add("installfiles", target:symbolfile(), { prefixdir = "SKSE/Plugins" })
    end)

    on_install(function (target)
        import("target.action.install")(target, { binaries = false, headers = false, libraries = false, packages = false })
    end)

    on_package(function (target)
        import("core.project.config")
        import("core.project.project")

        local archivename = target:name() .. "-" .. (target:version() or "0.0.0") .. ".zip"
        cprint("${dim}packaging %s .. ", archivename)

        local rootdir = path.join(os.tmpdir(), "packages", project.name() or "", target:name())
        os.tryrm(rootdir)

        local data = target:data("commonlib.plugin.package") or {}
        local installdir = path.join(rootdir, data.prefixdir or "")
        os.mkdir(installdir)

        local srcfiles, dstfiles = target:installfiles(installdir)
        if not (srcfiles and #srcfiles > 0 and dstfiles and #dstfiles > 0) then
            return
        end
        for idx, srcfile in ipairs(srcfiles) do
            os.trycp(srcfile, dstfiles[idx])
        end

        local archivedir = path.absolute(path.join(config.builddir(), "packages"))
        local archivefile = path.join(archivedir, archivename)
        os.tryrm(archivefile)

        local olddir = os.cd(rootdir)
        local archivefiles = os.files("**")
        os.cd(olddir)

        import("utils.archive").archive(archivefile, archivefiles, { curdir = rootdir })
        cprint("${dim}packaging %s to %s ... ${color.success}${text.success}", archivename, archivedir)
    end)

    after_build(function (target)
        import("core.project.depend")
        import("core.project.task")

        depend.on_changed(function ()
            local srcfiles, dstfiles = target:installfiles()
            if srcfiles and #srcfiles > 0 and dstfiles and #dstfiles > 0 then
                task.run("install")
            end
        end, { changed = target:is_rebuilt(), files = { target:targetfile() } })
    end)
