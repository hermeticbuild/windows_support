"""Selects the Visual Studio packages that make up the MSVC runtime."""

_ARCH_TO_MSVC_COMPONENT = {
    "arm": "Microsoft.VisualStudio.Component.VC.Tools.ARM",
    "arm64": "Microsoft.VisualStudio.Component.VC.Tools.ARM64",
    "arm64ec": "Microsoft.VisualStudio.Component.VC.Tools.ARM64EC",
    "x64": "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
    "x86": "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
}
ARCH_TO_REDIST_PACKAGE = {
    "arm": None,  # no modern desktop redist package
    "arm64": "Microsoft.VisualCpp.CRT.Redist.ARM64",
    "arm64ec": None,  # arm64ec binaries run against the x64/arm64 redists
    "x64": "Microsoft.VisualCpp.CRT.Redist.X64",
    "x86": "Microsoft.VisualCpp.CRT.Redist.X86",
}

def _language_rank(pkg):
    language = (pkg.get("language") or "neutral").lower()
    if language == "neutral":
        return 2
    if language == "en-us":
        return 1
    return 0

def _walk_dependencies(packages_by_id, frontier, selected, seen):
    for _ in range(len(packages_by_id)):
        if not frontier:
            break
        next_frontier = []
        for package_id in frontier:
            if seen.get(package_id, False):
                continue
            seen[package_id] = True
            pkg = packages_by_id.get(package_id)
            if pkg == None:
                continue
            selected[package_id] = pkg
            dependencies = pkg.get("dependencies", {})
            if type(dependencies) == "list":
                next_frontier.extend(sorted([dep.lower() for dep in dependencies]))
            else:
                next_frontier.extend(sorted([dep.lower() for dep in dependencies.keys()]))
        frontier = next_frontier

def collect_vctools_packages(installer_manifest, architectures, host_architectures = []):
    """Returns the VSIX packages to download, keyed by package id.

    Args:
        installer_manifest: the decoded Visual Studio installer manifest.
        architectures: target architectures to select tools and redists for.
        host_architectures: host architectures whose compilers are also selected.

    Returns:
        A dict of package id to manifest entry for every VSIX to download.
    """

    # Resource packages share one id across languages: keep the neutral or en-US one.
    packages_by_id = {}
    for pkg in installer_manifest.get("packages", []):
        package_id = pkg.get("id", "").lower()
        existing = packages_by_id.get(package_id)
        if existing == None or _language_rank(pkg) >= _language_rank(existing):
            packages_by_id[package_id] = pkg

    pending = []
    for arch in architectures:
        component = _ARCH_TO_MSVC_COMPONENT.get(arch)
        if component == None:
            fail("unknown architecture {}, do not know the correct MSVC tools package".format(arch))
        if component.lower() not in packages_by_id:
            fail("failed to find Visual Studio package {} in installer manifest".format(component))
        pending.append(component.lower())

        # The desktop VC redist packages are not reliably part of the tools
        # components' dependency closure, request them explicitly.
        redist_package = ARCH_TO_REDIST_PACKAGE.get(arch)
        if redist_package:
            if redist_package.lower() not in packages_by_id:
                fail("failed to find VC redist package {} in installer manifest".format(redist_package))
            pending.append(redist_package.lower())

    selected = {}
    seen = {}
    _walk_dependencies(packages_by_id, pending, selected, seen)

    # The tools components only depend on the HostX64 compilers. Add the
    # compilers of every other requested host at the versions already selected.
    # The version comes from any HostX64 compiler, whatever its target: with
    # architectures = ["arm64"] only HostX64.TargetARM64 is selected.
    prefix = "microsoft.vc."
    marker = ".tools.hostx64.target"
    versions = []
    for package_id in sorted(selected.keys()):
        if package_id.startswith(prefix) and package_id.endswith(".base") and marker in package_id:
            version = package_id[len(prefix):package_id.index(marker)]
            if version not in versions:
                versions.append(version)
    host_packages = []
    for host in host_architectures:
        if host == "x64":
            continue
        for version in versions:
            for arch in architectures:
                candidate = "{}{}.tools.host{}.target{}.base".format(prefix, version, host, arch)
                if candidate in packages_by_id:
                    host_packages.append(candidate)
    _walk_dependencies(packages_by_id, host_packages, selected, seen)

    vctools_packages = {}
    for package_id in sorted(selected.keys()):
        pkg = selected[package_id]
        if pkg.get("type", "").lower() != "vsix":
            continue
        payloads = pkg.get("payloads", [])
        if not payloads:
            fail("package {} has no payloads".format(package_id))
        vctools_packages[pkg.get("id", "")] = pkg

    return vctools_packages
