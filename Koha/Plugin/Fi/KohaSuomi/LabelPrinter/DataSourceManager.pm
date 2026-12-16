package Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceManager;
# Copyright 2015 KohaSuomi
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
use DateTime;
use Class::Inspector;
use Scalar::Util qw(blessed);

use Koha::Exceptions;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSource;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceSelector;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceFormatter;
use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::PdfCreator;
use C4::Items;
use C4::Biblio;
use Koha::Libraries;

use Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Logger;
my $log = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::Logger->get();

=head SYNOPSIS

This class is a front-end for querying DataSources capabilities

=cut

=head getAvailableDataSourceFunctions

@RETURNS ARRAYRef of data source function names

=cut

sub getAvailableDataSourceFunctions {
    return _introspectDataSourceProcessingFunctions() || [];
}

sub hasDataSourceFunction {
    my ($functionName) = @_;

    my $fullName = _getFullDataSourceFunctionName($functionName);
    if (exists &{$fullName}) {
        return 1;
    }
}

sub getAvailableDataFormatFunctions {
    return _introspectDataFormatFunctions() || [];
}

sub hasDataFormatFunction {
    my ($functionName) = @_;

    my $fullName = _getFullDataFormatFunctionName($functionName);
    if (exists &{$fullName}) {
        return 1;
    }
}

sub _getFullDataSourceFunctionName {
    my ($functionName) = @_;
    return "Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSource::public_$functionName";
}

sub _getFullDataFormatFunctionName {
    my ($functionName) = @_;
    return "Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceFormatter::public_$functionName";
}

sub executeDataSource {
    my ($element, $itemId) = @_;

    my $params = _getDataSourceParams($element, $itemId);

    if ($element->isFunction()) {
        return _executeDataSourceFunction($element, $params);
    }
    else {
        return _executeDataSourceSelector($element, $params);
    }
}

sub executeDataFormat {
    my ($element, $text) = @_;
    if ($text) {
        $text = _applyGeneralCustomAttributes($element, $text);
        my $funcName = _getFullDataFormatFunctionName($element->getDataFormat());
        no strict 'refs';
        my $s = \&{$funcName};
        return $s->( {text => $text}, $element );
    }
}

=head2 General custom attributes

Some custom attributes are not tied to a specific Data Source Formatter, but
transform the resolved data source value before it is given to whatever
formatter the Element uses. They are defined here, and applied by
_applyGeneralCustomAttributes() at the single choke point where every
Element's resolved value passes on its way to its formatter. Keys are matched
case-insensitively against the Element's custom attribute keys, so both
'year=1' and 'YEAR=1' trigger the same transformation.

Add new general custom attributes to %generalCustomAttributes as
'attributeName => { transformer => \&transformerSub, description => $str }',
where the transformer gets ($element, $text) and returns the transformed text,
or throws. The description is automatically shown in the GUI's data format
documentation.

=cut

my %generalCustomAttributes = (
    year => {
        transformer => \&_extractYear,
        description => "keeps only the year of the resolved value, e.g. item.dateaccessioned ".
                       "'2024-03-14' becomes '2024'. An empty value is not an error and stays empty. ".
                       "A value with no extractable year aborts the printing with an error listing the failing Item.",
    },
);

=head2 getAvailableGeneralCustomAttributes

@RETURNS ARRAYRef of HASHRefs { name => $str, description => $str }, of the
general custom attributes, sorted by name. Used to document the attributes
in the GUI, so the documentation automatically follows this Perl-side
definition.

=cut

sub getAvailableGeneralCustomAttributes {
    my @attrs;
    foreach my $name (sort keys %generalCustomAttributes) {
        push(@attrs, { name => $name, description => $generalCustomAttributes{$name}->{description} });
    }
    return \@attrs;
}

=head3 _applyGeneralCustomAttributes

Applies the Element's general custom attributes (see %generalCustomAttributes)
to the resolved data source value. Attributes not found in the registry are
left untouched - they belong to the specific Data Source Formatters
(scale, center, showtext, x-scale, y-scale, ...).

@PARAM1 Element
@PARAM2 String, the resolved data source value
@RETURNS String, the transformed value

=cut

sub _applyGeneralCustomAttributes {
    my ($element, $text) = @_;
    my $customAttr = $element->getCustomAttr();
    return $text unless ($customAttr && scalar(%$customAttr));
    foreach my $key (keys %$customAttr) {
        my $attr = $generalCustomAttributes{lc $key};
        next unless $attr;
        my $transformer = $attr->{transformer};
        if ($element->getDataFormat() eq 'image') {
            Koha::Exceptions::BadParameter->throw(error =>
                "The custom attribute '$key' cannot be used with the data format 'image'. ".
                "Transforming the image data would corrupt it. ".$element->_exceptionId());
        }
        $text = $transformer->($element, $text);
    }
    return $text;
}

=head3 _extractYear

The 'year=1' general custom attribute transformer. Keeps only the year
component of the value, e.g. '2024-03-14' -> '2024'. The first four-digit
group resembling a year is used, so other date formats (like '14.3.2024') work
as well.

An empty value is not an error - there is simply nothing to extract a year
from, and the value passes through as-is. A value with no extractable year is
an error, because silently printing the whole value instead of the year would
be very difficult to notice.

@THROWS Koha::Exceptions::BadParameter when no year can be extracted

=cut

sub _extractYear {
    my ($element, $text) = @_;
    return $text unless (defined $text && length $text);
    my ($year) = $text =~ /(\b(?:18|19|20|21)\d{2}\b)/;
    unless ($year) {
        Koha::Exceptions::BadParameter->throw(error =>
            "The custom attribute 'year=1' could not extract a year from the data source value '$text'. ".
            $element->_exceptionId());
    }
    return $year;
}

sub _executeDataSourceFunction {
    my ($element, $params) = @_;

    my $funcName = _getFullDataSourceFunctionName($element->getFunctionName());
    no strict 'refs';
    my $s = \&{$funcName};
    return $s->( $params );
}

sub _executeDataSourceSelector {
    my ($element, $params) = @_;

    return Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceSelector::select($element->getDataSource(), $params);
}

sub _getDataSourceParams {
    my ($element, $itemId) = @_;
    my $dbData = _getDatabaseData($itemId);
    my $biblio = Koha::Biblios->find($dbData->{item}->{biblionumber});
    my $record = $biblio->metadata->record;
    my $dsParams = _getDataSourceSubroutineParams($element);
    return [
        $dbData,
        $record,
        $element,
        $dsParams,
    ];
}
sub _getDatabaseData {
    my ($item) = @_;

    if (blessed($item) && $item->isa('Koha::Item')) {
        $item = $item = C4::Items::GetItem(undef,$item->barcode,undef);
    }
    elsif (not(ref $item eq 'HASH')) {
        $item = Koha::Items->find({ barcode => $item });
        $item = $item->unblessed if $item;
    }
    my $biblio = Koha::Biblios->find($item->{biblionumber});
    my $biblioitem = $biblio->biblioitem->unblessed if $biblio;
    $biblio = $biblio->unblessed if $biblio;
    my $homebranch = Koha::Libraries->find($item->{homebranch})->unblessed;
    return {
        biblio     => $biblio,
        biblioitem => $biblioitem,
        item       => $item,
        homebranch => $homebranch,
    };
}

sub _getDataSourceSubroutineParams {
    my ($element) = @_;

    my $ds = $element->getDataSource();
    if ($ds =~ /\((.+?)\)/) {
        my $paramString = $1;
        my @params = split(/(\s+|,)/, $paramString);
        return \@params;
    }
    return [];
}

=head _introspectDataSourceProcessingFunctions

    my $subroutines = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSource::_introspectDataSourceProcessingFunctions();

Get the dataSource processing subroutines DataSources-package provides.
@RETURNS ARRAYRef of subroutine names.
=cut

sub _introspectDataSourceProcessingFunctions {
    my $funcs = Class::Inspector->functions("Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSource");
    my @funcs;
    foreach my $func (@$funcs) {
        if ($func =~ s/^public_//) { #Remove "unintended" subroutines
            push(@funcs, $func);
        }
    }
    return \@funcs;
}

=head _introspectDataFormatFunctions

    my $subroutines = Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSource::_introspectDataFormatFunctions();

Get the dataSource formatting subroutines DataSourceFormatter-package provides.
@RETURNS ARRAYRef of subroutine names.
=cut

sub _introspectDataFormatFunctions {
    my $funcs = Class::Inspector->functions("Koha::Plugin::Fi::KohaSuomi::LabelPrinter::DataSourceFormatter");
    my @funcs;
    foreach my $func (@$funcs) {
        if ($func =~ s/^public_//) { #Remove "unintended" subroutines
            push(@funcs, $func);
        }
    }
    return \@funcs;
}

1;
