"""Rule that analyzes a DirectoryInfo target without executing its actions."""

load("@bazel_skylib//rules/directory:providers.bzl", "DirectoryInfo")

def _analyze_directory_info_impl(ctx):
    dir_info = ctx.attr.target[DirectoryInfo]
    out = ctx.actions.declare_file(ctx.label.name + ".txt")
    ctx.actions.write(out, dir_info.path + "\n")
    return [DefaultInfo(files = depset([out]))]

analyze_directory_info = rule(
    implementation = _analyze_directory_info_impl,
    attrs = {
        "target": attr.label(
            mandatory = True,
            providers = [DirectoryInfo],
        ),
    },
)
