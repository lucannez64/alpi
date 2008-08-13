#!/usr/bin/perl

use strict;
use Pod::XML;

my $parser = Pod::XML->new();
$parser->parse_from_file("./alpi.pl");
