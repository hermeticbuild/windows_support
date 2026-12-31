"""Checks which files stay in the Windows SDK include directories."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load("@windows_support//windows/private/extensions:windows_sdk.bzl", "keep_exposed_windows_sdk_files_for_testing")

_VERSION = "10.0.26100.0"
_INCLUDE_DIR = "sysroot/base/c/Include/" + _VERSION
_KEPT = [
    "shared/no_extension",
    "shared/sample.inl",
    "ucrt/sys/sample.h",
    "um/sample.h",
    "um/sample.idl.h",
    "winrt/sample.h",
]
_DELETED = [
    "shared/sample.acf",
    "shared/sample.mof",
    "ucrt/sys/sample.xml",
    "um/Upper.IDL",
    "um/sample.odl",
    "um/sample.xsd",
    "winrt/sample.idl",
]

def _fake_windows_sdk_impl(repository_ctx):
    for file in _KEPT + _DELETED:
        repository_ctx.file("{}/{}".format(_INCLUDE_DIR, file))
    keep_exposed_windows_sdk_files_for_testing(repository_ctx, "sysroot", _VERSION, ["x64"])
    repository_ctx.file("BUILD.bazel", """\
filegroup(
    name = "include",
    srcs = glob(["{}/**"]),
    visibility = ["//visibility:public"],
)
""".format(_INCLUDE_DIR))

fake_windows_sdk = repository_rule(implementation = _fake_windows_sdk_impl)

def _include_files_test_impl(ctx):
    env = analysistest.begin(ctx)
    files = analysistest.target_under_test(env)[DefaultInfo].files.to_list()
    names = [file.short_path.partition(_INCLUDE_DIR + "/")[2] for file in files]
    asserts.equals(env, _KEPT, sorted(names))
    return analysistest.end(env)

include_files_test = analysistest.make(_include_files_test_impl)
