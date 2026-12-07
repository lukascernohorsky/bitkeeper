
#!/bin/sh

set -eu

# BitKeeper: modernization for GNU groff >= 1.23
# Compatible with FreeBSD and Linux.

export LC_ALL=C

for cmd in git perl groff; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: Missing required command: $cmd" >&2
        exit 1
    fi
done

ROOT=$(git rev-parse --show-toplevel)
cd "$ROOT"

echo "Repository: $ROOT"
echo "Checking GNU groff version..."

VERSION=$(groff --version | sed -n '1p')

if ! printf '%s\n' "$VERSION" | perl -ne '
    if (/GNU groff.*?(\d+)\.(\d+)/) {
        exit(($1 > 1 || ($1 == 1 && $2 >= 23)) ? 0 : 1);
    }
    exit 1;
'; then
    echo "ERROR: GNU groff >= 1.23 is required." >&2
    exit 1
fi

echo "$VERSION"

# Do not overwrite existing tracked modifications.
if ! git diff --quiet || ! git diff --cached --quiet; then
    echo "ERROR: Git working tree contains modifications." >&2
    echo "Commit or stash them before running this script." >&2
    exit 1
fi

echo
echo "Searching and updating roff documentation..."

git ls-files -z -- man doc |
perl -0ne '
    chomp;
    my $file = $_;

    next unless -f $file;
    next if -l $file;
    next unless -T $file;

    open my $in, "<", $file or die "$file: $!";
    local $/;
    my $old = <$in>;
    close $in;

    next unless defined $old;

    my $new = $old;

    # Direct font selection.
    # Terminal output uses R; typeset output uses CR.
    $new =~ s{
        ^([.\x27][ \t]*)ft[ \t]+CW[ \t]*$
    }{
        "${1}ie t .ft CR\n${1}el .ft R"
    }gmex;

    # Existing conditional font selection.
    $new =~ s{
        (\bif[ \t]+t[ \t]+\.ft[ \t]+)CW\b
    }{${1}CR}gx;

    # Inline font escape sequences.
    # Font selection is handled by the device condition.
    $new =~ s{\\f\(CW}{\\f[CR]}g;
    $new =~ s{\\f\[CW\]}{\\f[CR]}g;

    next if $new eq $old;

    # Terminal devices may not provide CR.
    # Define a device-specific translation.
    my $mapping =
        ".\\\" GNU groff 1.23+ terminal font mapping\n" .
        ".if n .ftr CR R\n";

    if ($new =~ /\\f\[CR\]/ &&
        $new !~ /\.if n \.ftr CR R/) {

        # Preserve a leading preprocessor declaration.
        if ($new =~ /\A(\.\\\"[^\n]*\n)/) {
            $new =~ s/\A(\.\\\"[^\n]*\n)/$1$mapping/;
        } else {
            $new = $mapping . $new;
        }
    }

    open my $out, ">", $file or die "$file: $!";
    print {$out} $new;
    close $out or die "$file: $!";

    print "UPDATED: $file\n";
'

echo
echo "Updating deroff.tcl..."

if [ -f src/deroff.tcl ]; then
    perl -i -pe '
        if (/regsub/ && /CW/) {
            my $extra = $_;
            $extra =~ s/CW/CR/g;
            $_ .= $extra;
        }
    ' src/deroff.tcl
fi

echo
echo "Updating README.md..."

if [ -f README.md ]; then
    perl -i -pe '
        s/GNU groff(?! 1\.23)/GNU groff 1.23 or later/g;
    ' README.md
fi

echo
echo "Checking remaining CW references..."

git grep -n -I -w CW -- man doc src/deroff.tcl || true

echo
echo "Changed files:"
git diff --stat

echo
echo "Checking patch consistency:"
git diff --check

echo
echo "Modernization completed."
echo "Review changes using: git diff"
echo "No commit has been created."

