"""Unit tests for the msvc_runtime module extension helpers."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//windows/private/extensions:msvc_runtime.bzl", "msvc_runtime_testing")

_ROOT = "/sysroot/Contents/VC/Tools/MSVC/14.50.35717"

def _basename(path):
    return path[path.rfind("/") + 1:]

def _prune(tree, expected_names):
    """Runs _keep_only_children on an in-memory file tree.

    Args:
      tree: paths below _ROOT; a trailing "/" marks a directory.
      expected_names: the child names to keep.

    Returns:
      The sorted paths below _ROOT left afterwards, in the same notation.
    """
    fs = {_ROOT: True}
    for entry in tree:
        parts = entry.rstrip("/").split("/")
        for i in range(1, len(parts)):
            fs[_ROOT + "/" + "/".join(parts[:i])] = True
        fs[_ROOT + "/" + entry.rstrip("/")] = entry.endswith("/")

    def path(key):
        return struct(
            key = key,
            basename = _basename(key),
            exists = key in fs,
            is_dir = fs.get(key, False),
            readdir = lambda: [path(k) for k in sorted(fs) if k.startswith(key + "/") and "/" not in k[len(key) + 1:]],
            get_child = lambda name: path(key + "/" + name),
        )

    def delete(entry):
        for k in [k for k in fs if k == entry.key or k.startswith(entry.key + "/")]:
            fs.pop(k)

    def rename(src, dst):
        if dst.key in fs:
            fail("rename: {} already exists".format(dst.key))
        for k in [k for k in fs if k == src.key or k.startswith(src.key + "/")]:
            fs[dst.key + k[len(src.key):]] = fs.pop(k)

    msvc_runtime_testing.keep_only_children(
        struct(delete = delete, rename = rename),
        path(_ROOT),
        expected_names,
    )
    return sorted([k[len(_ROOT) + 1:] + ("/" if fs[k] else "") for k in fs if k != _ROOT])

def _keeps_exact_case_match_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(env, ["include/", "lib/"], _prune(["include/", "lib/", "bin/"], ["include", "lib"]))
    return unittest.end(env)

_keeps_exact_case_match_test = unittest.make(_keeps_exact_case_match_test_impl)

def _renames_differently_cased_children_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(
        env,
        ["include/", "include/a.h", "lib/", "lib/x64/", "lib/x64/a.lib"],
        _prune(["Include/", "Include/a.h", "LIB/", "LIB/x64/", "LIB/x64/a.lib", "bin/"], ["include", "lib"]),
    )
    return unittest.end(env)

_renames_differently_cased_children_test = unittest.make(_renames_differently_cased_children_test_impl)

def _merges_both_spellings_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(
        env,
        ["lib/", "lib/arm64/", "lib/arm64/b.lib", "lib/x64/", "lib/x64/a.lib", "lib/x64/c.lib"],
        _prune(
            [
                "LIB/",
                "LIB/x64/",
                "LIB/x64/a.lib",
                "lib/",
                "lib/arm64/",
                "lib/arm64/b.lib",
                "lib/x64/",
                "lib/x64/c.lib",
            ],
            ["lib"],
        ),
    )
    return unittest.end(env)

_merges_both_spellings_test = unittest.make(_merges_both_spellings_test_impl)

def _keeps_expected_spelling_on_clash_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(
        env,
        ["lib/", "lib/a/", "lib/a/x", "lib/b", "lib/c"],
        _prune(
            [
                "LIB/",
                "LIB/a",  # file vs directory: the expected spelling wins
                "LIB/b/",  # directory vs file: the expected spelling wins
                "LIB/b/y",
                "LIB/c",  # file vs file: the expected spelling wins
                "lib/",
                "lib/a/",
                "lib/a/x",
                "lib/b",
                "lib/c",
            ],
            ["lib"],
        ),
    )
    return unittest.end(env)

_keeps_expected_spelling_on_clash_test = unittest.make(_keeps_expected_spelling_on_clash_test_impl)

def msvc_runtime_test_suite(name):
    unittest.suite(
        name,
        _keeps_exact_case_match_test,
        _renames_differently_cased_children_test,
        _merges_both_spellings_test,
        _keeps_expected_spelling_on_clash_test,
    )
