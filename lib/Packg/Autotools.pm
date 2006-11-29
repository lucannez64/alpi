package Packg::Autotools;

use strict;
use IPC::Run qw( run timeout ) ;
use File::Basename;

use base qw/Packg/;

# this pkg uses autotools


# create file configure
sub autoreconf
{
    my ($self) = @_;

    # export automake env variable
    $ENV{AUTOMAKE} = "/usr/local/bin/automake-dyalog" if (exists $self->{DEPEND}->{DyALog});

    $self->cmd( msg => 'autoreconf', 
			  cmd => 'autoreconf', 
			  options => ["-i"]);
    
    delete $ENV{AUTOMAKE};
}

# create Makefile
sub configure
{
    my ($self) = @_;

    my @options = ("--prefix=$Packg::LENV{PREFIX}");
    push(@options,@{$self->{CONFIGURE}}) if (exists $self->{CONFIGURE});
    $self->cmd( msg => "configure @options", 
		cmd => "./configure",
		options => [ @options ]);
}

# install or update pkg
sub update {
    my ($self) = @_;

    while ($self->{UPDATED} != 1) {
	
	# if non local dep (like libxml2, libxslt...), check if installed in /usr/lib/
# 	if (exists $self->{NONLOCALDEP}) {
# 	    if ($self->{NONLOCALDEP}) {
# 		$self->{UPDATED} = 1 ;
# 		last;
# 	    }
# 	}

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
