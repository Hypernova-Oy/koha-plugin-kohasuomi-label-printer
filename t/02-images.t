#!/usr/env perl

use Modern::Perl;
use strict;
use warnings;

use Test::More;

use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceFormatter;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Dimensions;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Element;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Position;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Region;
use MIME::Base64 qw(encode_base64);
use t::Lib;
use GD;
use PDF::Reuse;

subtest("Scenario: Create image from base64", sub {
  plan tests => 2;

  my $imagedataBase64 = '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';

  my $img = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image->new($imagedataBase64);
  is($img->width, 136, "img width");
  is($img->height, 188, "img height");
});

subtest("Scenario: Creating an image from bad data dies", sub {
  plan tests => 1;

  my $badImagedataBase64 = "\xFF\x01i4509y0923f0932f0932jf09j32fj320f32jf3209jf0932fj32f9j32f0j209jf09j32f09j3209fj3209jf0932";
  eval {
    my $img = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image->new($badImagedataBase64);
  };
  ok($@, "Bad image data caught: $@");
});

=head2 Scenario: Image doesn't get interpolated lines

Some browsers can not display this image correctly.
Firefox can.
Chromium/Edge -based cannot, but instead cause the image to interlace, adding diagonal empty lines and making the image render much bigger than the original size.

=cut

subtest("Scenario: Image doesn't get interlaced lines", sub {
  plan tests => 9;

  my $imageThatUsedToCauseInterlacingBase64 = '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';
  my $img = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image->new($imageThatUsedToCauseInterlacingBase64);
  is($img->width, 136, "img width");
  is($img->height, 188, "img height");

  ok($img->isProgressive(), "Progressive (interlaced) JPEG is detected");

  my $normalized = $img->normalizedData();
  ok($normalized && length($normalized), "A baseline JPEG is produced");

  my $normalizedImg = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image->new(encode_base64($normalized, ''));
  ok(!$normalizedImg->isProgressive(), "Normalized image is not progressive (baseline SOF0)");
  is_deeply([$normalizedImg->getJpgDimensions()], [136, 188], "Dimensions preserved after normalization");

  my ($units, $xdensity, $ydensity) = _jfifDensity($normalized);
  is($units, 1, "Normalized image uses dots-per-inch units");
  is($xdensity, 72, "Normalized image X density is 72 DPI");
  is($ydensity, 72, "Normalized image Y density is 72 DPI");
});

subtest("Scenario: normalizedData() is JPEG-only", sub {
  plan tests => 3;

  my $pngBase64 = encode_base64("\x89PNG\r\n\x1a\n" . ("\x00" x 16), '');
  my $img = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image->new($pngBase64);
  ok(!$img->isJpeg(), "PNG data is not detected as JPEG");
  ok(!$img->isProgressive(), "PNG data is not detected as progressive");

  eval {
    $img->normalizedData();
  };
  ok($@, "normalizedData() dies on non-JPEG data");
});

subtest("Scenario: image element with corrupt PNG data source is rejected", sub {
  plan tests => 2;

  my $pngBase64 = encode_base64("\x89PNG\r\n\x1a\n" . ("\x00" x 16), '');
  my $sheet = t::Lib::mockSheet();
  my $region = $sheet->getRegionById(43);

  eval {
    Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Element->new($region, {
      id => 999,
      dimensions => { width => 20, height => 20 },
      position => { left => 1, top => 1 },
      boundingBox => 0,
      dataSource => '"' . $pngBase64 . '"',
      dataFormat => 'image',
      fontSize => 12,
      font => 'H',
      customAttr => '',
      colour => { r => 0, g => 0, b => 0, a => 1 },
    });
  };
  ok($@, "Element construction dies on non-JPEG image data source");
  like($@, qr/\[element999\]/, "Error identifies the failing element");
});

subtest("Scenario: embedded image XObject declares pixel dimensions", sub {
  plan tests => 3;

  my $file = "/tmp/label-printer-image-test-$$.pdf";
  my $gd = GD::Image->new(10, 20, 1);
  $gd->colorAllocate(200, 30, 30);
  my $jpeg = $gd->jpeg(90);
  my $base64 = encode_base64($jpeg, '');

  PDF::Reuse::prFile($file);
  my $sheet = t::Lib::mockSheet();
  my $element = $sheet->getRegionById(43)->getElements()->[0];
  $element->setCustomAttr('scale=1'); # display size differs from pixel size (the regression case)
  Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceFormatter::public_image({ text => $base64 }, $element);
  PDF::Reuse::prEnd();

  open(my $fh, '<:raw', $file) or die "open $file: $!";
  my $pdf = do { local $/; <$fh> };
  close($fh);
  unlink($file);

  my $ok = $pdf =~ m{/Subtype/Image.*?/Width (\S+) /Height (\S+) /BitsPerComponent}s;
  ok($ok, "Image XObject has /Width and /Height");
  is($1, "10", "Image XObject /Width equals the integer pixel width");
  is($2, "20", "Image XObject /Height equals the integer pixel height");
});

subtest("Scenario: PNG image with alpha channel", sub {
  plan tests => 10;

  my ($w, $h) = (20, 10);
  my $src = GD::Image->new($w, $h, 1);
  $src->alphaBlending(0);
  $src->saveAlpha(1);
  my $red = $src->colorAllocateAlpha(255, 0, 0, 0);       # opaque
  my $transparent = $src->colorAllocateAlpha(0, 0, 0, 127); # fully transparent
  $src->filledRectangle(0, 0, $w-1, $h-1, $red);
  $src->filledRectangle(0, 0, 9, 9, $transparent);        # top-left quadrant fully transparent

  my $img = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image->new(encode_base64($src->png, ''));
  ok($img->isPng(), "PNG image is detected as PNG");
  ok(!$img->isJpeg(), "PNG image is not detected as JPEG");
  is($img->width, $w, "PNG width comes from the IHDR chunk");
  is($img->height, $h, "PNG height comes from the IHDR chunk");

  my $smask = $img->alphaSmaskStream();
  ok(defined $smask && length($smask) > 0, "An SMask stream is produced");
  my $plane = Compress::Zlib::uncompress($smask);
  ok(defined $plane, "The SMask stream is valid Flate-compressed data");
  is(length($plane), $w*$h, "The uncompressed plane has w*h 8-bit samples");
  is(ord(substr($plane, 0, 1)), 0, "A fully transparent pixel maps to 0");
  is(ord(substr($plane, 5*$w + 15)), 255, "A fully opaque pixel maps to 255");

  my $jpeg = $img->rgbJpeg();
  ok(substr($jpeg, 0, 2) eq "\xFF\xD8", "The color planes are re-encoded as a JPEG");
});

subtest("Scenario: palette PNG keeps its binary transparency", sub {
  plan tests => 4;

  my $src = GD::Image->new(8, 8, 0); # palette image
  my $red = $src->colorAllocate(255, 0, 0);
  my $white = $src->colorAllocate(255, 255, 255);
  $src->filledRectangle(0, 0, 7, 7, $red);
  $src->filledRectangle(0, 0, 3, 7, $white);
  $src->transparent($white); # tRNS: the white index is transparent

  my $img = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Image->new(encode_base64($src->png, ''));
  ok($img->isPng(), "Palette PNG is detected as PNG");
  is($img->width, 8, "Palette PNG width");
  my $plane = Compress::Zlib::uncompress($img->alphaSmaskStream());
  is(ord(substr($plane, 4*8 + 0)), 0, "A tRNS-transparent palette pixel maps to 0");
  is(ord(substr($plane, 4*8 + 5)), 255, "An opaque palette pixel maps to 255");
});

subtest("Scenario: image element accepts a PNG data source", sub {
  plan tests => 2;

  my $src = GD::Image->new(6, 6, 1);
  $src->alphaBlending(0);
  $src->saveAlpha(1);
  $src->colorAllocateAlpha(10, 20, 30, 0);
  $src->filledRectangle(0, 0, 5, 5, $src->colorAllocateAlpha(10, 20, 30, 0));
  my $pngBase64 = encode_base64($src->png, '');

  my $sheet = t::Lib::mockSheet();
  my $region = $sheet->getRegionById(43);
  my $element;
  eval {
    $element = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Element->new($region, {
      id => 998,
      dimensions => { width => 20, height => 20 },
      position => { left => 1, top => 1 },
      boundingBox => 0,
      dataSource => '"' . $pngBase64 . '"',
      dataFormat => 'image',
      fontSize => 12,
      font => 'H',
      customAttr => '',
      colour => { r => 0, g => 0, b => 0, a => 1 },
    });
  };
  ok(!$@, "Element construction accepts a valid PNG image: ".($@ // ''));
  is($element->getDataSource(), '"'.$pngBase64.'"', "The PNG data source is stored as-is, preserving the alpha channel");
});

subtest("Scenario: embedded PNG XObjects carry SMask alpha channels", sub {
  plan tests => 5;

  my $file = "/tmp/label-printer-png-test-$$.pdf";
  my ($w, $h) = (20, 10);
  my $src = GD::Image->new($w, $h, 1);
  $src->alphaBlending(0);
  $src->saveAlpha(1);
  my $red = $src->colorAllocateAlpha(255, 0, 0, 0);
  my $transparent = $src->colorAllocateAlpha(0, 0, 0, 127);
  $src->filledRectangle(0, 0, $w-1, $h-1, $red);
  $src->filledRectangle(0, 0, 9, 9, $transparent);
  my $base64 = encode_base64($src->png, '');

  PDF::Reuse::prFile($file);
  my $sheet = t::Lib::mockSheet();
  my $element = $sheet->getRegionById(43)->getElements()->[0];
  $element->setCustomAttr('scale=1');
  #Embed two PNGs, to verify the object numbering supports many images in one PDF
  Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceFormatter::public_image({ text => $base64 }, $element);
  Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceFormatter::public_image({ text => $base64 }, $element);
  PDF::Reuse::prEnd();

  open(my $fh, '<:raw', $file) or die "open $file: $!";
  my $pdf = do { local $/; <$fh> };
  close($fh);
  unlink($file);

  my @smaskRefs = ($pdf =~ m{/Subtype/Image[^>]*?/SMask (\d+) 0 R}g);
  is(scalar(@smaskRefs), 2, "Both PNG images are embedded with an /SMask reference");
  is(scalar(my @rgb = ($pdf =~ m{/ColorSpace/DeviceRGB/BitsPerComponent 8/Filter/DCTDecode}g)),
     2, "Both color planes are embedded as DCTDecode RGB images");
  for my $smaskNr (@smaskRefs) {
    ok($pdf =~ m{(?<![0-9])$smaskNr 0 obj\s*<<[^>]*?/ColorSpace/DeviceGray[^>]*?/Filter/FlateDecode}s,
       "SMask object $smaskNr is a DeviceGray FlateDecode image");
  }
  my @names = ($pdf =~ m{/Name/(Ig\d+)}g);
  is(scalar(@names), 2, "Both images got unique internal names");
});

done_testing();

sub _jfifDensity {
    my ($data) = @_;
    return () unless defined $data && length($data) > 4;
    return () unless substr($data, 0, 2) eq "\xFF\xD8";
    my $len = length($data);
    my $pos = 2;
    while ($pos + 4 <= $len) {
        return () unless ord(substr($data, $pos, 1)) == 0xFF;
        my $marker = ord(substr($data, $pos + 1, 1));
        last if $marker == 0xD9 || $marker == 0xDA;
        if ($marker == 0xFF) { $pos += 1; next; }
        if ($marker == 0x01 || ($marker >= 0xD0 && $marker <= 0xD7)) {
            $pos += 2;
            next;
        }
        my $segLen = unpack('n', substr($data, $pos + 2, 2));
        if ($marker == 0xE0 && $segLen >= 16 && substr($data, $pos + 4, 5) eq "JFIF\0") {
            my $units = ord(substr($data, $pos + 11, 1));
            my $xdensity = unpack('n', substr($data, $pos + 12, 2));
            my $ydensity = unpack('n', substr($data, $pos + 14, 2));
            return ($units, $xdensity, $ydensity);
        }
        $pos += 2 + $segLen;
    }
    return ();
}
