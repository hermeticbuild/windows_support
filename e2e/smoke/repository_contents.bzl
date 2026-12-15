"""Lists the top-level entries of another repository."""

def _repository_contents_impl(repository_ctx):
    root = repository_ctx.path(repository_ctx.attr.file).dirname
    names = sorted([entry.basename for entry in root.readdir()])
    repository_ctx.file("contents.txt", "".join([name + "\n" for name in names]))
    repository_ctx.file("BUILD.bazel", 'exports_files(["contents.txt"])\n')

repository_contents = repository_rule(
    implementation = _repository_contents_impl,
    attrs = {
        "file": attr.label(
            doc = "A file at the root of the repository to list.",
            mandatory = True,
        ),
    },
)
