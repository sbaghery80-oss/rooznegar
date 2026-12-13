# Rooznegar font asset

The app bundles Vazirmatn v33.003 (Regular and Bold) at build time from the official upstream repository:
https://github.com/rastikerdar/vazirmatn

The font is licensed under the SIL Open Font License 1.1. The CI workflow downloads the two TTF files into this directory before Flutter dependency resolution and builds. For a local build, download the same two files from the upstream `fonts/ttf` directory into this folder first.
