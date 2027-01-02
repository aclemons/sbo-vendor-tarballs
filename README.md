# sbo-vendor-tarballs

This repository hold vendored dependency tarballs for
[SlackBuilds.org](https://slackbuilds.org) scripts, allowing them to be built
offline. The archives are stored as release assets with the scripts used to
create them so users can regenerate them if desired. That means you don't need
to trust my tarballs and can re-create them yourself to verify.

## Mirrors

- https://github.com/aclemons/sbo-vendor-tarballs (primary - used in .info
  files)
- https://codeberg.org/aclemons/sbo-vendor-tarballs (mirror)

## Convention

| Item        | Format                          | Example                      |
| ----------- | ------------------------------- | ---------------------------- |
| Release tag | `<pkg>-<version>`               | `gopls-0.25.0`               |
| Asset name  | `<pkg>-<version>-vendor.tar.gz` | `gopls-0.25.0-vendor.tar.gz` |

## Generating a tarball for a project using google-go-lang

    scripts/make-go-vendor.sh <pkg> <version> <tarball-url> [module-subdir]

    # example
    OUTDIR=/tmp/out scripts/make-go-vendor.sh gopls 0.25.0 \
      https://github.com/golang/tools/archive/gopls/v0.25.0/tools-gopls-v0.25.0.tar.gz \
      gopls

The output should be stable for the same go version, so you should get the same
checksum in that case. The release notes will indicate what go version was used.

## Generating a tarball for a project using haskell (cabal)

    scripts/make-cabal-vendor.sh <pkg> <version> <tarball-url> <index-state> [solver-args...]

    OUTDIR=/tmp/out scripts/make-cabal-vendor.sh pandoc 3.8.3 \
      https://hackage.haskell.org/package/pandoc-cli-3.8.3/pandoc-cli-3.8.3.tar.gz \
      2027-01-01T00:00:00Z --constraint='pandoc +embed_data_files'

    OUTDIR=/tmp/out scripts/make-cabal-vendor.sh haskell-ShellCheck 0.12.0 \
      https://hackage.haskell.org/package/ShellCheck-0.12.0/ShellCheck-0.12.0.tar.gz \
      2027-01-01T00:00:00Z

The fourth arg is the hackage index timestamp that the dependencies are solved
against. This should the value from the release notes of the published tarball.
If the slackbuild uses any solver arguments in its `cabal.project.local` config,
you must pass those same ones here.

There can be architecture related choices made by the solver. For example, when
vendoring pandoc, we get 202 dependencies on x86_64 and 203 and i586. I'll tag
and publish the one that is a superset so the vendor tarball can be used on
either arch when building. The release notes will indicate what ghc,
cabal-version and index timestamp were used.

## License

MIT, see [LICENSE](LICENSE).
