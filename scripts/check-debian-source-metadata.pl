#!/usr/bin/perl
# SPDX-License-Identifier: Apache-2.0
# Verify one unsigned, binary-free Debian source upload set. No extraction.
# Dpkg::Control is supplied by dpkg-dev and Digest::SHA is core Perl.
use strict;
use warnings;
use Dpkg::Control;
use Digest::SHA;

@ARGV == 2 or die "Usage: $0 directory expected-snapshot-version\n";
my ($directory, $version) = @ARGV;
$version =~ /\A([0-9]+\.[0-9]+\.[0-9]+\+git[0-9]{14}\.[0-9a-f]{12,64})-1\z/
    or die "Invalid expected source snapshot version\n";
my $upstream = $1;
my $dsc = "bitkeeper_$version.dsc";
my @archives = ("bitkeeper_$upstream.orig.tar.gz",
                "bitkeeper_$version.debian.tar.xz");
my %expected = map { $_ => 1 } ($dsc, @archives);

-d $directory && !-l $directory or die "Invalid source output directory\n";
opendir my $dh, $directory or die "Cannot open source directory: $!\n";
while (defined(my $name = readdir $dh)) {
    next if $name eq '.' || $name eq '..';
    delete $expected{$name} or die "Unexpected source output entry: $name\n";
    my $path = "$directory/$name";
    -f $path && -s $path && !-l $path
        or die "Nonregular or empty source output: $name\n";
}
closedir $dh or die "Cannot close source directory: $!\n";
die "Missing source output entries: " . join(', ', sort keys %expected) . "\n" if %expected;

open my $dsc_fh, '<:raw', "$directory/$dsc" or die "Cannot open $dsc: $!\n";
# Repeated headers can be ambiguous between different Deb822 consumers.
# Reject them before parsing, and reject a signed wrapper on this unsigned
# local preparation path. Continuation values are left to Dpkg::Control.
my %headers;
while (defined(my $line = <$dsc_fh>)) {
    next if $line =~ /\A\s/;
    $line =~ /\A([A-Za-z0-9][A-Za-z0-9-]*):/
        or die "Invalid unsigned source metadata header\n";
    die "Duplicate source metadata header\n" if $headers{lc $1}++;
}
seek $dsc_fh, 0, 0 or die "Cannot rewind $dsc: $!\n";
my $control = Dpkg::Control->new(type => CTRL_DSC, allow_pgp => 0);
$control->parse($dsc_fh, $dsc) or die "Empty source metadata\n";
while (defined(my $line = <$dsc_fh>)) {
    die "Extra source metadata stanza\n" if $line =~ /\S/;
}
close $dsc_fh or die "Cannot close $dsc: $!\n";

my %identity = (Format => '3.0 (quilt)', Source => 'bitkeeper',
                Binary => 'bitkeeper', Architecture => 'any', Version => $version);
for my $field (sort keys %identity) {
    defined $control->{$field} && $control->{$field} eq $identity{$field}
        or die "Wrong $field in $dsc\n";
}
my %remaining = map { $_ => 1 } @archives;
my $checksums = $control->{'Checksums-Sha256'} // die "Missing SHA256 source inventory\n";
for my $line (split /\n/, $checksums) {
    next if $line =~ /\A\s*\z/;
    $line =~ /\A\s*([0-9a-f]{64})\s+([1-9][0-9]*)\s+(\S+)\s*\z/
        or die "Invalid SHA256 source record\n";
    my ($digest, $size, $name) = ($1, $2, $3);
    delete $remaining{$name} or die "Unexpected or duplicate source archive in SHA256 inventory\n";
    open my $in, '<:raw', "$directory/$name" or die "Cannot open $name: $!\n";
    -s $in == $size or die "Wrong source archive size: $name\n";
    my $actual = Digest::SHA->new(256)->addfile($in)->hexdigest;
    close $in or die "Cannot close $name: $!\n";
    $actual eq $digest or die "SHA256 mismatch for source archive: $name\n";
}
die "Missing SHA256 source entries: " . join(', ', sort keys %remaining) . "\n" if %remaining;
print "BK_DEBIAN_SOURCE_METADATA_OK\n";
