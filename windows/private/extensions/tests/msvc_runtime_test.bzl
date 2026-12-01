"""Unit tests for the msvc_runtime module extension helpers."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//windows/private/extensions:msvc_runtime.bzl", "msvc_runtime_testing")

_URL = "https://example.invalid/VisualStudio.vsman"
_INTEGRITY = "sha256-qOhU+p8/uurCfXME4pfxZg1xN0ATid61fPeYPzPBb+8="

def _fake_module_ctx(captured):
    def extension_metadata(**kwargs):
        captured.update(kwargs)
        return struct(**kwargs)

    return struct(
        root_module_has_non_dev_dependency = True,
        extension_metadata = extension_metadata,
    )

def _metadata_for(url, integrity):
    captured = {}
    msvc_runtime_testing.extension_metadata(
        _fake_module_ctx(captured),
        "msvc_runtime",
        {"url": url, "integrity": integrity},
    )
    return captured

def _reproducible_with_pinned_manifest_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(env, True, _metadata_for(_URL, _INTEGRITY).get("reproducible"))
    return unittest.end(env)

_reproducible_with_pinned_manifest_test = unittest.make(_reproducible_with_pinned_manifest_test_impl)

def _not_reproducible_without_integrity_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(env, False, _metadata_for(_URL, "").get("reproducible"))
    return unittest.end(env)

_not_reproducible_without_integrity_test = unittest.make(_not_reproducible_without_integrity_test_impl)

def _not_reproducible_without_url_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(env, False, _metadata_for("", _INTEGRITY).get("reproducible"))
    return unittest.end(env)

_not_reproducible_without_url_test = unittest.make(_not_reproducible_without_url_test_impl)

def msvc_runtime_test_suite(name):
    unittest.suite(
        name,
        _reproducible_with_pinned_manifest_test,
        _not_reproducible_without_integrity_test,
        _not_reproducible_without_url_test,
    )
