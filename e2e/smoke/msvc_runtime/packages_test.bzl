"""Checks which packages of the Visual Studio installer manifest are downloaded."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("@windows_support//windows/private/extensions:msvc_runtime.bzl", "collect_packages_to_download_for_testing")  # buildifier: disable=bzl-visibility

_COMMON = [
    "Microsoft.VC.14.50.18.0.CRT.Headers.base",
]
_X64 = [
    "Microsoft.VC.14.50.18.0.CRT.Redist.X64.base",
    "Microsoft.VC.14.50.18.0.CRT.x64.Desktop.base",
    "Microsoft.VisualCpp.CRT.Redist.X64",
]
_ARM64 = [
    "Microsoft.VC.14.50.18.0.CRT.ARM64.Desktop.base",
    "Microsoft.VC.14.50.18.0.CRT.Redist.ARM64.base",
    "Microsoft.VisualCpp.CRT.Redist.ARM64",
]
_UNUSED = [
    "Microsoft.VC.14.50.18.0.CRT.Redist.x64.OneCore.Desktop.base",
    "Microsoft.VC.14.50.18.0.CRT.x64.OneCore.Desktop.base",
    "Microsoft.VC.14.50.18.0.CRT.x86.Desktop.base",
    "Microsoft.VC.14.50.18.0.Premium.Tools.HostARM64.TargetX64.base",
    "Microsoft.VC.14.50.18.0.Premium.Tools.HostX64.TargetARM64.base",
    "Microsoft.VC.14.50.18.0.Premium.Tools.HostX64.TargetX64.base",
]

def _packages_test_impl(ctx):
    env = unittest.begin(ctx)
    vsix_ids = _COMMON + _X64 + _ARM64 + _UNUSED
    manifest = {
        "packages": [
            {"id": id, "payloads": [{}], "type": "Vsix"}
            for id in vsix_ids
        ] + [
            {"dependencies": {id: "" for id in vsix_ids}, "id": id, "type": "Component"}
            for id in [
                "Microsoft.VisualStudio.Component.VC.Tools.ARM64",
                "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
            ]
        ],
    }
    for architectures, expected in [
        (["x64"], _COMMON + _X64),
        (["arm64"], _COMMON + _ARM64),
        (["x64", "arm64"], _COMMON + _X64 + _ARM64),
    ]:
        packages = collect_packages_to_download_for_testing(manifest, architectures)
        asserts.equals(env, sorted(expected), sorted(packages.keys()))
    return unittest.end(env)

packages_test = unittest.make(_packages_test_impl)
