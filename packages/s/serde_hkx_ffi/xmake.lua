-- serde_hkx_ffi: C FFI static library of serde-hkx (built from source with cargo).
--
-- Requirements: Rust toolchain (`cargo` in PATH) with the rust target of the build platform
-- (e.g. `rustup target add aarch64-unknown-linux-gnu` when cross compiling).
--
-- Usage:
--   add_requires("serde_hkx_ffi 2.0.0")       -- tag
--   add_requires("serde_hkx_ffi <commit sha>") -- any commit
--   add_requires("serde_hkx_ffi main")        -- branch head
package("serde_hkx_ffi")
    set_kind("library", { headeronly = false })
    set_homepage("https://github.com/SARDONYX-sard/serde-hkx")
    set_description("C FFI for serde-hkx: Havok HKX(amd64/win32) <-> XML converter.")
    set_license("Apache-2.0 OR MIT")

    add_urls("https://github.com/SARDONYX-sard/serde-hkx.git")

    -- tag -> commit sha
    add_versions("2.0.0", "2b684a347375adc82be733e3d85077adbcec873a")

    -- `xmake plat|arch` -> rust target triple
    local function rust_triple(package)
        local arch = package:arch()
        local plat = package:plat()
        if plat == "windows" then
            return ({ x64 = "x86_64-pc-windows-msvc", x86 = "i686-pc-windows-msvc", arm64 = "aarch64-pc-windows-msvc" })[arch]
        elseif plat == "mingw" then
            return ({ x86_64 = "x86_64-pc-windows-gnu", i386 = "i686-pc-windows-gnu" })[arch]
        elseif plat == "linux" then
            return ({ x86_64 = "x86_64-unknown-linux-gnu", i386 = "i686-unknown-linux-gnu", arm64 = "aarch64-unknown-linux-gnu", ["arm64-v8a"] = "aarch64-unknown-linux-gnu" })[arch]
        elseif plat == "macosx" then
            return ({ x86_64 = "x86_64-apple-darwin", arm64 = "aarch64-apple-darwin" })[arch]
        end
    end

    on_load(function (package)
        -- Native libs required by the Rust std of a staticlib
        -- (see `cargo rustc -p serde_hkx_ffi --lib -- --print native-static-libs`).
        if package:is_plat("windows") then
            package:add("syslinks", "kernel32", "ntdll", "userenv", "ws2_32", "dbghelp", "synchronization", "bcrypt", "advapi32")
        elseif package:is_plat("mingw") then
            package:add("syslinks", "kernel32", "ntdll", "userenv", "ws2_32", "dbghelp", "synchronization", "bcrypt", "advapi32", "gcc_eh", "pthread")
        elseif package:is_plat("linux") then
            package:add("syslinks", "gcc_s", "util", "rt", "pthread", "m", "dl", "c")
        elseif package:is_plat("macosx") then
            package:add("syslinks", "System", "c", "m")
            package:add("frameworks", "CoreFoundation", "Security")
        end
    end)

    on_install("windows|x64", "windows|x86", "windows|arm64", "mingw|x86_64", "mingw|i386",
               "linux|x86_64", "linux|i386", "linux|arm64", "linux|arm64-v8a",
               "macosx|x86_64", "macosx|arm64", function (package)
        import("lib.detect.find_tool")

        local cargo = find_tool("cargo")
        if not cargo then
            raise("serde_hkx_ffi: `cargo` not found. Install the Rust toolchain (https://rustup.rs).")
        end

        local triple = rust_triple(package)
        local envs = { CARGO_TARGET_DIR = path.absolute("target") }

        -- MSVC: match the C runtime of the consumer (/MT -> static CRT).
        if package:is_plat("windows") then
            local runtimes = package:runtimes()
            if runtimes and runtimes:find("MT", 1, true) then
                envs.RUSTFLAGS = "-C target-feature=+crt-static"
            end
        end

        -- NOTE: Rust std always links the release CRT, so a release build is used even for debug packages.
        os.vrunv(cargo.program, { "build", "--locked", "--release", "-p", "serde_hkx_ffi", "--target", triple }, { envs = envs })

        local libname = package:is_plat("windows") and "serde_hkx_ffi.lib" or "libserde_hkx_ffi.a"
        os.cp(path.join("target", triple, "release", libname), package:installdir("lib"))
        os.cp("crates/serde_hkx_ffi/test/serde_hkx_ffi.h", package:installdir("include"))
    end)

    on_test(function (package)
        assert(package:has_cfuncs("serde_hkx_ffi_convert", { includes = "serde_hkx_ffi.h" }))
    end)
