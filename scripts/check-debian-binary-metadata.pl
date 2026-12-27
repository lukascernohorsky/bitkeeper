#!/usr/bin/perl
# SPDX-License-Identifier: Apache-2.0
# Validate unsigned binary-only Debian metadata against the actual artifacts.
# dpkg-dev already supplies Dpkg::Control; Digest::SHA is core Perl.
use strict;
use warnings;
use Dpkg::Control;
use Digest::SHA;

@ARGV >= 5 or die "Usage: $0 directory version architecture changes buildinfo [deb-or-ddeb ...]\n";
my ($directory, $version, $architecture, $changes, $buildinfo, @debs) = @ARGV;
@debs or die "Missing binary package inventory\n";

my %binaries;
foreach my $deb (@debs) {
    $deb =~ /\A(bitkeeper)_[^\/]+\.deb\z/ ||
    $deb =~ /\A(bitkeeper-dbgsym)_[^\/]+\.d?deb\z/
        or die "Unexpected binary package name: $deb\n";
    die "Duplicate binary package: $1\n" if $binaries{$1}++;
}
die "Missing primary binary package\n" unless $binaries{bitkeeper};

sub verify_control {
    my ($filename, $type, @expected) = @_;
    my $path = "$directory/$filename";
    my $control = Dpkg::Control->new(type => $type, allow_pgp => 0);
    open my $fh, '<:raw', $path or die "Cannot open $filename: $!\n";
    $control->parse($fh, $filename) or die "Empty metadata: $filename\n";
    while (my $line = <$fh>) {
        die "Extra metadata stanza: $filename\n" if $line =~ /\S/;
    }
    close $fh or die "Cannot close $filename: $!\n";
    my %fields = (Source => 'bitkeeper', Version => $version, Architecture => $architecture);
    foreach my $field (sort keys %fields) {
        die "Wrong $field in $filename\n"
            unless defined $control->{$field} && $control->{$field} eq $fields{$field};
    }
    my @actual_binaries = sort split /\s+/, ($control->{Binary} // '');
    die "Wrong Binary inventory in $filename\n"
        unless join(' ', @actual_binaries) eq join(' ', sort keys %binaries);

    my %remaining = map { $_ => 1 } @expected;
    my $checksums = $control->{'Checksums-Sha256'} // die "Missing SHA256 in $filename\n";
    foreach my $line (split /\n/, $checksums) {
        next if $line =~ /\A\s*\z/;
        $line =~ /\A\s*([0-9a-f]{64})\s+([0-9]+)\s+(\S+)\s*\z/
            or die "Invalid SHA256 record in $filename\n";
        my ($digest, $size, $name) = ($1, $2, $3);
        delete $remaining{$name} or die "Unexpected or duplicate artifact $name in $filename\n";
        my $artifact = "$directory/$name";
        die "Missing or nonregular artifact $name\n" unless -f $artifact && !-l $artifact;
        open my $in, '<:raw', $artifact or die "Cannot open $name: $!\n";
        die "Wrong size for $name in $filename\n" unless -s $in == $size;
        my $actual = Digest::SHA->new(256)->addfile($in)->hexdigest;
        close $in or die "Cannot close $name: $!\n";
        die "SHA256 mismatch for $name in $filename\n" unless $actual eq $digest;
    }
    die "Missing artifacts in $filename: " . join(', ', sort keys %remaining) . "\n" if %remaining;
}

verify_control($buildinfo, CTRL_FILE_BUILDINFO, @debs);
verify_control($changes, CTRL_FILE_CHANGES, @debs, $buildinfo);
