-- Minimal project used by CI to verify that a package can be installed.
--
-- Usage (from this directory):
--   XMAKE_TEST_PACKAGE="serde_hkx_ffi 2.0.0" xmake require -y -v -D
add_repositories("sard-repo ..", { rootdir = os.scriptdir() })

local package = os.getenv("XMAKE_TEST_PACKAGE")
if not package or package == "" then
    raise("XMAKE_TEST_PACKAGE is not set. e.g. XMAKE_TEST_PACKAGE=\"serde_hkx_ffi\"")
end
add_requires(package)
