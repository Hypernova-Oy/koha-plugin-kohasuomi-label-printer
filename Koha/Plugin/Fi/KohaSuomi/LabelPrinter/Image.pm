package Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image;

# Copyright 2025 Hypernova Oy
#
# This file is part of Koha.
#
# Koha is free software; you can redistribute it and/or modify it under the
# terms of the GNU General Public License as published by the Free Software
# Foundation; either version 3 of the License, or (at your option) any later
# version.
#
# Koha is distributed in the hope that it will be useful, but WITHOUT ANY
# WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR
# A PARTICULAR PURPOSE.  See the GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License along
# with Koha; if not, write to the Free Software Foundation, Inc.,
# 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.

use Modern::Perl;
use strict;
use warnings;

use GD;
use MIME::Base64;

use Koha::Exceptions;

use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Logger;
my $log = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Logger->get();

sub new { my ($class, $jpgPathOrDataBase64) = @_;
  my $data = _getDataFromPathOrData($jpgPathOrDataBase64);
  my $self = bless({data => $data}, $class);
  ($self->{width}, $self->{height}) = $self->getJpgDimensions();
  return $self;
}

sub data {return $_[0]->{data}}
sub width {return $_[0]->{width}}
sub height {return $_[0]->{height}}

sub getJpgDimensions {
    my ($self) = @_;
    my $frame = $self->_frameHeader();
    return (undef, undef) unless $frame;
    return ($frame->{width}, $frame->{height});
}

=head2 isJpeg

Returns 1 when the data is a JPEG image (starts with SOI and contains a
frame header), 0 otherwise.

=cut

sub isJpeg {
    my ($self) = @_;
    return 0 unless defined $self->data && length($self->data) > 4;
    return 0 unless substr($self->data, 0, 2) eq "\xFF\xD8";
    return ($self->_frameHeader()) ? 1 : 0;
}

=head2 isProgressive

Returns 1 when the JPEG uses progressive DCT encoding (SOF2 and friends),
which Chromium/Edge's PDF renderer (PDFium) mis-decodes when embedded as
a DCTDecode stream. This is the "interlacing" some browsers exhibit.

=cut

sub isProgressive {
    my ($self) = @_;
    my $frame = $self->_frameHeader();
    return 0 unless $frame;
    return ($frame->{marker} == 0xC2 || $frame->{marker} == 0xC6
         || $frame->{marker} == 0xCA || $frame->{marker} == 0xCE) ? 1 : 0;
}

=head2 normalizedData

Returns JPEG data that is safe to embed in a PDF for all browsers:
a baseline (SOF0) JPEG with a JFIF density of 72 DPI.

Progressive images are re-encoded to baseline via GD (lossy, quality 100).
Baseline images only get a lossless JFIF density metadata patch.

=cut

sub normalizedData {
    my ($self) = @_;
    return $self->{normalizedData} if $self->{normalizedData};

    unless ($self->isJpeg()) {
        Koha::Exceptions::BadParameter->throw(error => __PACKAGE__."::normalizedData():> data is not a valid JPEG image");
    }

    my $data = $self->data;
    if ($self->isProgressive()) {
        my $gd = GD::Image->newFromJpegData($data);
        unless ($gd) {
            Koha::Exceptions::BadParameter->throw(error => __PACKAGE__."::normalizedData():> could not decode the progressive JPEG to re-encode it as baseline");
        }
        $data = $gd->jpeg(100);
    }
    $data = _setJfifDensity72($data);

    $self->{normalizedData} = $data;
    return $data;
}

# Walks the JPEG markers up to the first SOF (frame header) and returns
# its marker code and pixel dimensions, or undef when no frame is found.
sub _frameHeader {
    my ($self) = @_;
    my $data = $self->data;
    return undef unless defined $data && length($data) > 4;
    return undef unless substr($data, 0, 2) eq "\xFF\xD8";

    my $len = length($data);
    my $pos = 2;
    while ($pos + 4 <= $len) {
        return undef unless ord(substr($data, $pos, 1)) == 0xFF;
        my $marker = ord(substr($data, $pos + 1, 1));
        return undef if $marker == 0xD9 || $marker == 0xDA; # EOI/SOS before any frame
        if ($marker == 0xFF) { $pos += 1; next; }            # fill byte
        if ($marker == 0x01 || ($marker >= 0xD0 && $marker <= 0xD7)) {
            $pos += 2;                                       # stand-alone marker, no length
            next;
        }
        if ($marker >= 0xC0 && $marker <= 0xCF
            && $marker != 0xC4 && $marker != 0xC8 && $marker != 0xCC) {
            my $height = unpack('n', substr($data, $pos + 5, 2));
            my $width  = unpack('n', substr($data, $pos + 7, 2));
            return { marker => $marker, width => $width, height => $height };
        }
        my $segLen = unpack('n', substr($data, $pos + 2, 2));
        $pos += 2 + $segLen;
    }
    return undef;
}

# Patches the JFIF APP0 header's density to 72 DPI (units=1). Returns the
# unchanged data when no JFIF APP0 segment is present.
sub _setJfifDensity72 {
    my ($data) = @_;
    return $data unless defined $data && length($data) > 4;
    return $data unless substr($data, 0, 2) eq "\xFF\xD8";

    my $len = length($data);
    my $pos = 2;
    while ($pos + 4 <= $len) {
        return $data unless ord(substr($data, $pos, 1)) == 0xFF;
        my $marker = ord(substr($data, $pos + 1, 1));
        last if $marker == 0xD9 || $marker == 0xDA;
        if ($marker == 0xFF) { $pos += 1; next; }
        if ($marker == 0x01 || ($marker >= 0xD0 && $marker <= 0xD7)) {
            $pos += 2;
            next;
        }
        my $segLen = unpack('n', substr($data, $pos + 2, 2));
        if ($marker == 0xE0 && $segLen >= 16 && substr($data, $pos + 4, 5) eq "JFIF\0") {
            # JFIF payload: "JFIF\0"(5) version(2) units(1) Xdensity(2) Ydensity(2)
            substr($data, $pos + 11, 1, "\x01");
            substr($data, $pos + 12, 2, pack('n', 72));
            substr($data, $pos + 14, 2, pack('n', 72));
            return $data;
        }
        $pos += 2 + $segLen;
    }
    return $data;
}

sub _getDataFromPathOrData { my ($jpgPathOrData) = @_;
  my $imgData;
  if (-e $jpgPathOrData) {
    open(my $fh, '<:raw', $jpgPathOrData) or die($!);
    $imgData = do { local $/; <$fh> };
    close($fh);
  }
  else {
    $imgData = $jpgPathOrData;
  }
  isValidBase64($imgData); #dies
  $imgData = MIME::Base64::decode_base64($imgData);
  return $imgData;
}

sub isValidBase64 { my ($string) = @_; # claude.io
  my $logDataShortened = (length($string) > 50) ? substr($string, 0, 50).'...' : $string;
  my @cc = caller(0);

  # Remove whitespace (Base64 can have line breaks)
  $string =~ s/\s+//g;
  # Empty string is technically valid Base64
  unless(defined $string && length $string) {
    Koha::Exceptions::BadParameter->throw(error => $cc[3]."():> Image data base64 validity check - given data '$logDataShortened' is empty.");
  }
  # Check if length is multiple of 4 (Base64 requirement)
  unless(length($string) % 4 == 0) {
    Koha::Exceptions::BadParameter->throw(error => $cc[3]."():> Image data base64 validity check - given data '$logDataShortened' is not of multiples of 4.");
  }
  # Check if it only contains valid Base64 characters
  # Valid: A-Z, a-z, 0-9, +, /, and = for padding
  unless($string =~ /^[A-Za-z0-9+\/]*={0,2}$/) {
    Koha::Exceptions::BadParameter->throw(error => $cc[3]."():> Image data base64 validity check - given data '$logDataShortened' contains invalid characters.");
  }
  # Check padding is only at the end
  if($string =~ /=[^=]/) {
    Koha::Exceptions::BadParameter->throw(error => $cc[3]."():> Image data base64 validity check - given data '$logDataShortened' has bad padding '==='. Expected to find it only at the end of the data.");
  }
  return 1;
}

1;
