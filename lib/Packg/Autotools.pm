package Packg::Autotools;

use strict;
use base qw/Packg/;

# this pkg uses autotools


# create file configure
sub autoreconf
{
    my $self = shift;

    # export automake env variable
    $ENV{AUTOMAKE} = "automake-dyalog" if (exists $self->{DEPEND}->{DyALog});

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

# return version number
sub version
{
    my $self = shift;
    
    if (exists $self->{VERSION}) {

	my ($cmd, $options) = @{$self->{VERSION}};
	
	my @linux32 = ();
	push(@linux32,'linux32') if ($Packg::config->linux32);
	my ($in, $out, $err);

	#tmp:
	return 0 if ((!-x "/usr/bin/$cmd") && (!-x $Packg::LENV{BINDIR}."/$cmd") ) ;
	
	Packg::run [@linux32, $cmd, split (/ /, $options) ], \$in, \$out, \$err;
	chomp $out;
	return $out if($out);

# 	$self->cmd( msg     => 'check version',
# 		    cmd     => $cmd,
# 		    options => (split (/ /, $options)));

    }
    return 0;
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
	if ($self->{NAME} eq 'DyALog' && $Packg::config->gforge_user ne '') {
	    my $time = time() - 120;
	    my @pl_files = glob ("Compiler/*.pl");
	    utime($time,$time,@pl_files);
	}

	$self->configure();
	$self->install(); # make, make install, in Packg.pm
    }
}
1;
