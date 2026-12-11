# Debian reference recipe

Copy this directory to `debian/` in a clean source checkout. Replace the placeholder maintainer, add a release changelog and complete machine-readable copyright metadata, then run `dpkg-buildpackage -b -us -uc`. Validate with lintian and test installation/removal in a clean Debian container. This reference builds the GUI-inclusive package using system dependencies only.
