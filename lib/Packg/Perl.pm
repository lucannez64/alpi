package Packg::Perl;

use strict;
use base qw/Packg/;

# this pkg is a perl pkg: contains Makefile.pl

sub version {
    my $self = shift;

    my $mod = @{$self->{VERSION}}[1];

    return 0 unless (-e $Packg::LENV{PERLDIRV}."/$mod.pm");

    require "$Packg::LENV{PERLDIRV}/$mod.pm";
    return "$mod"->VERSION;
}

sub update {
    my $self = shift;

    while ($self->{UPDATED} == -1) {

	last if $self->uptodate();
	
	$self->update_depend(); # update dependencies first
	Packg::verbose "----------------\nHandling package $self->{NAME}\n----------------";
	$self->download(); # download sources
	# create Makefile
	$self->cmd( msg => "configure (with Perl)",
		    cmd => "perl",
		    options => ['Makefile.PL',
				"PREFIX=$Packg::LENV{PREFIX}", 
				"INSTALLSITEBIN=$Packg::LENV{BINDIR}",
				"INSTALLSITESCRIPT=$Packg::LENV{BINDIR}",
				"INSTALLSITEMAN1DIR=$Packg::LENV{MANDIR}/man1",
				"INSTALLSITEMAN3DIR=$Packg::LENV{MANDIR}/man3"
				]
		    ); 
	$self->install(); # make, make install
    }
}
1;
