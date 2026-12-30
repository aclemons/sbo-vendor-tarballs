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
    OUTDIR=/tmp/out scripts/make-go-vendor.sh gopls 0.25.0 https://github.com/golang/tools/archive/gopls/v0.25.0/tools-gopls-v0.25.0.tar.gz gopls

The output should be stable for the same go version, so you should get the same
checksum in that case. The release notes will indicate what go version was used.

## License

MIT, see [LICENSE](LICENSE).
