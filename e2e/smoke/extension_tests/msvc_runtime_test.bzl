"""Unit tests for the msvc_runtime module extension helpers."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")

# These tests exercise private helpers on purpose; they live in this e2e module
# because CI only runs `bazel test //...` in the e2e modules.
# buildifier: disable=bzl-visibility
load("@windows_support//windows/private/extensions:msvc_runtime.bzl", "msvc_runtime_testing")

_URL = "https://example.invalid/VisualStudio.vsman"
_INTEGRITY = "sha256-qOhU+p8/uurCfXME4pfxZg1xN0ATid61fPeYPzPBb+8="
_CHANNEL_URL = "https://example.invalid/channel"
_FACTS_KEY = "visual_studio_installer_manifest_v1"

def _fake_module_ctx(captured = None, facts = {}):
    def extension_metadata(**kwargs):
        captured.update(kwargs)
        return struct(**kwargs)

    # No `download` attribute: a test that reaches the network path fails.
    return struct(
        root_module_has_non_dev_dependency = True,
        extension_metadata = extension_metadata,
        facts = facts,
    )

def _metadata_for(url, integrity):
    captured = {}
    msvc_runtime_testing.extension_metadata(
        _fake_module_ctx(captured),
        "msvc_runtime",
        {"url": url, "integrity": integrity},
    )
    return captured

def _resolve(facts, channel_url, url, integrity):
    return msvc_runtime_testing.resolve_installer_manifest_from_module_facts(
        _fake_module_ctx(facts = facts),
        channel_url,
        url,
        integrity,
        _FACTS_KEY,
    )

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

def _stored_fact_is_reused_test_impl(ctx):
    env = unittest.begin(ctx)

    # Resolve once, store the result the way the extension does, and resolve
    # again with the same request. The second call must return the stored
    # fact instead of re-resolving, so a channel-derived manifest URL recorded
    # in the lockfile stays pinned.
    stored = _resolve({}, _CHANNEL_URL, _URL, _INTEGRITY)
    stored = stored | {"url": "https://example.invalid/from-facts.vsman"}
    resolved = _resolve({_FACTS_KEY: stored}, _CHANNEL_URL, _URL, _INTEGRITY)
    asserts.equals(env, "https://example.invalid/from-facts.vsman", resolved["url"])
    return unittest.end(env)

_stored_fact_is_reused_test = unittest.make(_stored_fact_is_reused_test_impl)

def _stored_fact_for_other_request_is_ignored_test_impl(ctx):
    env = unittest.begin(ctx)
    stored = _resolve({}, _CHANNEL_URL, "https://example.invalid/old.vsman", "")
    resolved = _resolve({_FACTS_KEY: stored}, _CHANNEL_URL, _URL, _INTEGRITY)
    asserts.equals(env, _URL, resolved["url"])
    asserts.equals(env, _INTEGRITY, resolved["integrity"])
    return unittest.end(env)

_stored_fact_for_other_request_is_ignored_test = unittest.make(_stored_fact_for_other_request_is_ignored_test_impl)

def msvc_runtime_test_suite(name):
    unittest.suite(
        name,
        _reproducible_with_pinned_manifest_test,
        _not_reproducible_without_integrity_test,
        _not_reproducible_without_url_test,
        _stored_fact_is_reused_test,
        _stored_fact_for_other_request_is_ignored_test,
    )
