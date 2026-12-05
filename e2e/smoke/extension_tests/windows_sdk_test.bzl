"""Unit tests for the windows_sdk module extension helpers."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")

# See msvc_runtime_test.bzl for why this loads a private file.
# buildifier: disable=bzl-visibility
load("@windows_support//windows/private/extensions:windows_sdk.bzl", "windows_sdk_testing")

def _metadata_for(root_module_has_non_dev_dependency):
    captured = {}

    def extension_metadata(**kwargs):
        captured.update(kwargs)
        return struct(**kwargs)

    windows_sdk_testing.extension_metadata(
        struct(
            root_module_has_non_dev_dependency = root_module_has_non_dev_dependency,
            extension_metadata = extension_metadata,
        ),
        "windows_sdk",
    )
    return captured

def _reproducible_for_direct_dep_test_impl(ctx):
    env = unittest.begin(ctx)
    metadata = _metadata_for(True)
    asserts.equals(env, True, metadata.get("reproducible"))
    asserts.equals(env, ["windows_sdk"], metadata.get("root_module_direct_deps"))
    asserts.equals(env, [], metadata.get("root_module_direct_dev_deps"))
    return unittest.end(env)

_reproducible_for_direct_dep_test = unittest.make(_reproducible_for_direct_dep_test_impl)

def _reproducible_for_dev_dep_test_impl(ctx):
    env = unittest.begin(ctx)
    metadata = _metadata_for(False)
    asserts.equals(env, True, metadata.get("reproducible"))
    asserts.equals(env, [], metadata.get("root_module_direct_deps"))
    asserts.equals(env, ["windows_sdk"], metadata.get("root_module_direct_dev_deps"))
    return unittest.end(env)

_reproducible_for_dev_dep_test = unittest.make(_reproducible_for_dev_dep_test_impl)

def windows_sdk_test_suite(name):
    unittest.suite(
        name,
        _reproducible_for_direct_dep_test,
        _reproducible_for_dev_dep_test,
    )
