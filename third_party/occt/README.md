# Open CASCADE Technology notices

AssemView uses Open CASCADE Technology 8.0.2.

- Project: https://dev.opencascade.org/
- License: GNU Lesser General Public License version 2.1, with the OCCT exception.
- Source archive SHA-256:
  `ab834000f0b4c39979a1a0312179d03f43bd4477c40cb6e275b9cf0170552916`

The source snapshot is intentionally not committed because it is large. Run
`./scripts/bootstrap-occt.sh` with the official archive or set
`OCCT_SOURCE_URL` to restore the exact source tree used by the build.

For release distribution, run `./scripts/package-compliance-sources.sh`. The
generated archive includes the app source, OCCT source, license texts, viewer
source, and the build scripts needed to modify OCCT and relink AssemView.
