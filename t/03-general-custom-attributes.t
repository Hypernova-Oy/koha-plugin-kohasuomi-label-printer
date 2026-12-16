#!/usr/bin/env perl

use Modern::Perl;
use strict;
use warnings;

use Test::More tests => 5;

use t::Lib;
use GD;
use PDF::Reuse;
use MIME::Base64 qw(encode_base64);
use Koha::Database;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Element;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::PdfCreator;

sub makeElement {
    my ($sheet, $params) = @_;
    my $region = $sheet->getRegionById(43);
    return Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Sheet::Element->new($region, {
        id => 920,
        dimensions => { width => 60, height => 10 },
        position => { left => 1, top => 1 },
        boundingBox => 0,
        dataSource => '"2024-03-14"',
        dataFormat => 'oneLiner',
        fontSize => 12,
        font => 'H',
        customAttr => '',
        colour => { r => 0, g => 0, b => 0, a => 1 },
        %$params,
    });
}

subtest("Scenario: year=1 extracts the year component", sub {
    plan tests => 6;

    my $sheet = t::Lib::mockSheet();
    my $e = makeElement($sheet, { customAttr => 'year=1' });
    is(Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::_applyGeneralCustomAttributes($e, '2024-03-14'),
       '2024', "ISO date keeps only the year");
    is(Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::_applyGeneralCustomAttributes($e, '14.3.2024'),
       '2024', "Dotted date keeps only the year");
    is(Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::_applyGeneralCustomAttributes($e, '2024-03-14 10:00:00'),
       '2024', "Datetime keeps only the year");
    is(Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::_applyGeneralCustomAttributes($e, ''),
       '', "An empty value is not an error and stays empty");
    is(Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::_applyGeneralCustomAttributes($e, undef),
       undef, "undef passes through");

    my $eUpper = makeElement($sheet, { customAttr => 'YEAR=1' });
    is(Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::_applyGeneralCustomAttributes($eUpper, '2024-03-14'),
       '2024', "The attribute key is matched case-insensitively");
});

subtest("Scenario: year=1 aborts when no year can be extracted", sub {
    plan tests => 3;

    my $sheet = t::Lib::mockSheet();
    my $e = makeElement($sheet, { customAttr => 'year=1', dataSource => '"no year here"' });

    eval { Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::_applyGeneralCustomAttributes($e, 'no year here'); };
    ok($@, "Dies when the value has no extractable year");
    like($@, qr/year=1/, "The error names the custom attribute");
    like($@, qr/'no year here'/, "The error shows the offending value");
});

subtest("Scenario: non-general attributes pass through and the image formatter is guarded", sub {
    plan tests => 3;

    my $sheet = t::Lib::mockSheet();
    my $e = makeElement($sheet, { customAttr => 'center=1' });
    is(Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::_applyGeneralCustomAttributes($e, 'hello'),
       'hello', "Non-general custom attributes leave the value untouched");

    my $img = makeElement($sheet, { customAttr => 'year=1', dataFormat => 'image',
                                    dataSource => '"'.encode_base64(GD::Image->new(4, 4, 1)->jpeg(90), '').'"' });
    eval { Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::_applyGeneralCustomAttributes($img, 'QUJDRA=='); };
    ok($@, "year=1 on the image data format dies");
    like($@, qr/cannot be used with the data format 'image'/, "The error explains the image guard");
});

subtest("Scenario: the general custom attributes are introspectable for the GUI documentation", sub {
    plan tests => 3;

    my $attrs = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager::getAvailableGeneralCustomAttributes();
    ok(ref($attrs) eq 'ARRAY' && scalar(@$attrs) >= 1, "General custom attributes are listed");
    is($attrs->[0]{name}, 'year', "The 'year' attribute is listed first, with a description");
    ok($attrs->[0]{description}, "And the description is non-empty");
});

subtest("Scenario: label errors are collected and the remaining labels are still rendered", sub {
    plan tests => 7;

    my $schema = Koha::Database->schema;
    $schema->storage->txn_begin;
    my $plugin = Koha::Plugin::Fi::KohaSuomi::LabelPrinter->new(); #This implicitly calls install()
    my $foundBarcodes = $schema->storage->dbh->selectcol_arrayref(
        "SELECT barcode FROM items WHERE barcode IS NOT NULL LIMIT 2");
    my $barcodes = scalar(@$foundBarcodes) == 2 ? $foundBarcodes : [ '26901', '26901' ];

    #A failing Element: no year can be extracted from the value.
    my $sheet = t::Lib::mockSheet();
    my $region = $sheet->getRegionById(43);
    push(@{$region->getElements()},
         makeElement($sheet, { id => 921, customAttr => 'year=1', dataSource => '"no-year-here"' }));

    my $creator = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::PdfCreator->new(
        {margins => undef, sheet => $sheet, file => '/tmp/03-errors-test.pdf'});
    my $filePath = $creator->create($barcodes);
    ok($filePath, "The PDF is created despite the failing Element");
    ok(-s $filePath, "And the PDF file has content");
    my $errors = $creator->getErrors();
    is(scalar(@$errors), scalar(@$barcodes), "One error per printed label");
    like($errors->[0], qr/Item '\Q$barcodes->[0]\E'/, "The error is tagged with the failing Item's barcode");
    like($errors->[0], qr/year=1/, "The error names the failing custom attribute");

    #The happy path
    my $sheet2 = t::Lib::mockSheet();
    my $region2 = $sheet2->getRegionById(43);
    push(@{$region2->getElements()},
         makeElement($sheet2, { id => 922, customAttr => 'year=1', dataSource => '"2024-03-14"' }));
    my $creator2 = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::PdfCreator->new(
        {margins => undef, sheet => $sheet2, file => '/tmp/03-ok-test.pdf'});
    my $filePath2 = $creator2->create($barcodes);
    ok($filePath2 && -s $filePath2, "A valid year=1 Element renders fine");
    is(scalar(@{$creator2->getErrors()}), 0, "And collects no errors");
    $schema->storage->txn_rollback;
});
