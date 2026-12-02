"""Tests for selecting the MSVC compiler packages."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load(":vctools_packages.bzl", "collect_vctools_packages")

def _vsix(package_id, dependencies = []):
    return {
        "id": package_id,
        "type": "Vsix",
        "payloads": [{"fileName": package_id + ".vsix", "url": "https://example.invalid/" + package_id}],
        "dependencies": {dep: {} for dep in dependencies},
    }

_MANIFEST = {
    "packages": [
        {
            "id": "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
            "type": "Component",
            "dependencies": {"Microsoft.VC.14.50.18.0.Tools.HostX64.TargetX64.base": {}},
        },
        {
            "id": "Microsoft.VisualStudio.Component.VC.Tools.ARM64",
            "type": "Component",
            "dependencies": {"Microsoft.VC.14.50.18.0.Tools.HostX64.TargetARM64.base": {}},
        },
        _vsix("Microsoft.VC.14.50.18.0.Tools.HostX64.TargetX64.base"),
        _vsix("Microsoft.VC.14.50.18.0.Tools.HostX64.TargetARM64.base"),
        _vsix("Microsoft.VC.14.50.18.0.Tools.HostARM64.TargetX64.base", ["Microsoft.VC.14.50.18.0.CRT.Headers.base"]),
        _vsix("Microsoft.VC.14.50.18.0.Tools.HostARM64.TargetARM64.base"),
        _vsix("Microsoft.VC.14.50.18.0.CRT.Headers.base"),
        {"id": "Microsoft.VisualCpp.CRT.Redist.X64", "type": "Group"},
        {"id": "Microsoft.VisualCpp.CRT.Redist.ARM64", "type": "Group"},
    ],
}

def _ids(packages):
    return sorted([id.lower() for id in packages.keys()])

def _default_hosts_test_impl(ctx):
    env = unittest.begin(ctx)
    packages = collect_vctools_packages(_MANIFEST, ["x64", "arm64"])
    asserts.equals(env, [
        "microsoft.vc.14.50.18.0.tools.hostx64.targetarm64.base",
        "microsoft.vc.14.50.18.0.tools.hostx64.targetx64.base",
    ], _ids(packages))
    return unittest.end(env)

_default_hosts_test = unittest.make(_default_hosts_test_impl)

def _arm64_host_test_impl(ctx):
    env = unittest.begin(ctx)
    packages = collect_vctools_packages(_MANIFEST, ["x64", "arm64"], ["x64", "arm64"])
    asserts.equals(env, [
        "microsoft.vc.14.50.18.0.crt.headers.base",
        "microsoft.vc.14.50.18.0.tools.hostarm64.targetarm64.base",
        "microsoft.vc.14.50.18.0.tools.hostarm64.targetx64.base",
        "microsoft.vc.14.50.18.0.tools.hostx64.targetarm64.base",
        "microsoft.vc.14.50.18.0.tools.hostx64.targetx64.base",
    ], _ids(packages))
    return unittest.end(env)

_arm64_host_test = unittest.make(_arm64_host_test_impl)

def _host_limited_to_targets_test_impl(ctx):
    env = unittest.begin(ctx)
    packages = collect_vctools_packages(_MANIFEST, ["x64"], ["arm64"])
    asserts.false(env, "Microsoft.VC.14.50.18.0.Tools.HostARM64.TargetARM64.base" in packages)
    asserts.true(env, "Microsoft.VC.14.50.18.0.Tools.HostARM64.TargetX64.base" in packages)
    return unittest.end(env)

_host_limited_to_targets_test = unittest.make(_host_limited_to_targets_test_impl)

def _arm64_only_test_impl(ctx):
    env = unittest.begin(ctx)

    # No x64 target: the version must still be found from HostX64.TargetARM64.
    packages = collect_vctools_packages(_MANIFEST, ["arm64"], ["arm64"])
    asserts.equals(env, [
        "microsoft.vc.14.50.18.0.tools.hostarm64.targetarm64.base",
        "microsoft.vc.14.50.18.0.tools.hostx64.targetarm64.base",
    ], _ids(packages))
    return unittest.end(env)

_arm64_only_test = unittest.make(_arm64_only_test_impl)

def vctools_packages_test_suite(name):
    unittest.suite(
        name,
        _default_hosts_test,
        _arm64_host_test,
        _host_limited_to_targets_test,
        _arm64_only_test,
    )
