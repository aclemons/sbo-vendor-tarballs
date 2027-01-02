#!/usr/bin/env python3
#
# This script is used by make-cabal-vendor.sh to write the manifest,
# SHA256SUMS and revised .cabal files of a vendored cabal dependency tarball.
#
# Usage: cabal-vendor-manifest.py <plan.json> <01-index.tar> <index-state> <outdir>

import datetime as dt
import json
import sys
import tarfile
from pathlib import Path
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from typing import Any

    Package = tuple[str, str]

ARGC = 5


# The install-plan json has entries (called units by cabal) and if the "style"
# is "global" it is a hackage package. "local" ones come from the source tree
# itself. (There are also boot packages, but they don't have a style attribute
# and we ignore them when vendoring)
def plan_packages(plan: "dict[str, Any]", style: str) -> "list[Package]":
    return sorted(
        {
            (unit["pkg-name"], unit["pkg-version"])
            for unit in plan["install-plan"]
            if unit.get("style") == style
        }
    )


def read_index(
    index_path: str, packages: "list[Package]", cutoff: int
) -> "tuple[dict[Package, list[bytes]], dict[Package, str]]":
    wanted: dict[str, Package] = {}

    for name, ver in packages:
        wanted[f"{name}/{ver}/{name}.cabal"] = (name, ver)
        wanted[f"{name}/{ver}/package.json"] = (name, ver)

    cabal_files: dict[Package, list[bytes]] = {}
    sha256: dict[Package, str] = {}

    with tarfile.open(index_path) as index:
        for member in index:
            fileobj = index.extractfile(member)

            # skip entries newer than the index-state
            if member.name not in wanted or member.mtime > cutoff or fileobj is None:
                continue

            key = wanted[member.name]

            name, ver = key
            data = fileobj.read()

            if member.name.endswith(".cabal"):
                cabal_files.setdefault(key, []).append(data)
            else:
                targets = json.loads(data)["signed"]["targets"]
                target = targets[f"<repo>/package/{name}-{ver}.tar.gz"]
                sha256[key] = target["hashes"]["sha256"]

    return cabal_files, sha256


def main(plan_path: str, index_path: str, index_state: str, outdir_path: str) -> None:
    cutoff = int(dt.datetime.strptime(index_state, "%Y-%m-%dT%H:%M:%S%z").timestamp())
    outdir = Path(outdir_path)

    with Path(plan_path).open() as f:
        plan = json.load(f)

    deps = plan_packages(plan, "global")
    local = plan_packages(plan, "local")

    cabal_files, sha256 = read_index(index_path, deps + local, cutoff)

    missing = [
        f"{n}-{v}" for n, v in deps if (n, v) not in cabal_files or (n, v) not in sha256
    ]

    if missing:
        sys.exit(f"not in the index at {index_state}: {' '.join(missing)}")

    (outdir / "revisions").mkdir(parents=True, exist_ok=True)

    with (
        (outdir / "manifest").open("w") as manifest,
        (outdir / "SHA256SUMS").open("w") as sums,
    ):
        for key in deps:
            name, ver = key

            revisions = cabal_files[key]

            # original upload is revision 0
            revision = len(revisions) - 1

            entry = f"{name}-{ver}"

            if revision > 0:
                entry += f"_{revision}"

            manifest.write(f"{entry}\n")

            sums.write(f"{sha256[key]}  {name}-{ver}.tar.gz\n")

            if revision > 0:
                (outdir / "revisions" / f"{name}-{ver}.cabal").write_bytes(
                    revisions[-1]
                )

    for name, ver in local:
        revision = len(cabal_files.get((name, ver), [])) - 1

        if revision > 0:
            sys.stderr.write(
                f"warning: {name}-{ver} has hackage revision {revision}. The slackbuild will need to handle this for the vendor tarball to work."
            )


if __name__ == "__main__":
    if len(sys.argv) != ARGC:
        sys.exit(
            f"Usage: {sys.argv[0]} <plan.json> <01-index.tar> <index-state> <outdir>"
        )

    main(*sys.argv[1:])
