package Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Element::Image;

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

use MIME::Base64 qw(encode_base64);

use Koha::Exceptions;

use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image;

=head2 validate

Validates and normalizes the image data of an Element whose data format is
'image'.

The element's data source must be a quoted base64-encoded JPEG or PNG (a
static text selector). It is validated and, for JPEGs, normalized to a
baseline (SOF0) JPEG with 72 DPI; PNGs are validated to be decodable and
stored as-is, so their alpha channel is preserved. Then the element's data
source is rewritten with the normalized base64 so the stored sheet is safe to
render in all browsers.

@PARAM1 Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Element
@THROWS Koha::Exceptions::BadParameter if the data source is not a valid JPEG
or PNG image

=cut

sub validate {
    my ($element) = @_;

    my $dataSource = $element->getDataSource();
    # Only static (quoted) base64 can be validated at save time. Dynamic
    # selectors/functions are resolved at print time and cannot be checked here.
    return unless defined $dataSource && $dataSource =~ /^\s*"(.+)"\s*$/s;

    my $image = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image->new($1); # dies on bad base64

    if ($image->isPng()) {
        # PNGs are stored as-is to preserve the alpha channel. Make sure GD can
        # actually decode it, so a corrupted image doesn't blow up at print time.
        eval {
            $image->gdImage();
        };
        if ($@) {
            Koha::Exceptions::BadParameter->throw(error =>
                "dataFormat 'image' got a PNG image which could not be decoded. ".$element->_exceptionId()." : $@");
        }
        return;
    }

    unless ($image->isJpeg()) {
        Koha::Exceptions::BadParameter->throw(error =>
            "dataFormat 'image' requires a base64-encoded JPEG or PNG image. ".$element->_exceptionId());
    }

    my $normalizedBase64 = encode_base64($image->normalizedData(), '');
    $element->setDataSource('"'.$normalizedBase64.'"');
}

1;
