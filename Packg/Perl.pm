package Packg::Perl;

use strict;
use base qw/Packg/;

# this pkg is a perl pkg

############################################
# Purpose    : Get version number

sub version {
    my $self = shift;

    my $mod = @{$self->{VERSION}}[1];

    return 0 unless (-e $Packg::LENV{PERLDIRV}."/$mod.pm"); # tmp
    #`perl -M$mod -e {}`;
    
    require "$mod.pm";
    return "$mod"->VERSION;
}

############################################
# Purpose    : Generate Makefile

sub create_make {
    my $self = shift;

    # create Makefile
    $self->cmd( msg => "configure (with Perl)",
		cmd => "perl",
		options => ['Makefile.PL',
			    #"LIB=$Packg::LENV{PREFIX}/lib",
			    "PREFIX=$Packg::LENV{PREFIX}", 
			    "INSTALLSITEBIN=$Packg::LENV{BINDIR}",
			    "INSTALLSITESCRIPT=$Packg::LENV{BINDIR}",
			    "INSTALLSITEMAN1DIR=$Packg::LENV{MANDIR}/man1",
			    "INSTALLSITEMAN3DIR=$Packg::LENV{MANDIR}/man3",
			    #"INSTALLSITELIB=$Packg::LENV{LIBDIR}",
			    #"INSTALLPRIVLIB=$Packg::LENV{LIBDIR}",
			    ]
		); 
}
1;
