package Packg::Autotools;

use strict;
use IPC::Run qw( run timeout ) ;
use File::Basename;

use base qw/Packg/;

# this pkg uses autotools


# create file configure
sub autoreconf
{
    my $self = shift;

    # export automake env variable
    $ENV{AUTOMAKE} = "$Packg::LENV{BINDIR}/automake-dyalog" if (exists $self->{DEPEND}->{DyALog});

    $self->cmd( msg => 'autoreconf', 
			  cmd => 'autoreconf', 
			  options => ["-i"]);
    
    delete $ENV{AUTOMAKE};
}

# create Makefile
sub configure
{
    my $self = shift;

    my @options = ("--prefix=$Packg::LENV{PREFIX}");
    push(@options,@{$self->{CONFIGURE}}) if (exists $self->{CONFIGURE});
    $self->cmd( msg => "configure @options", 
		cmd => "./configure",
		options => [ @options ]);
}

# install or update pkg
sub update {
    my $self = shift;

    while ($self->{UPDATED} != 1) {

	last if $self->uptodate();

	$self->update_depend(); # update dependencies first
	Packg::verbose "----------------\nHandling package $self->{NAME}\n----------------";
	$self->download(); # download sources
	$self->autoreconf() unless $self->{NONLOCALDEP};
	
	# change .pl files date
	if ($self->{NAME} eq 'DyALog') {
	    my $time = time() - 120;
	    my @pl_files = glob ("Compiler/*.pl");
	    utime($time,$time,@pl_files);
	}

	$self->configure();
	$self->install(); # make, make install, in Packg.pm
    }
}
1;
