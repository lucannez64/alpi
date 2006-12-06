package Packg::Binary;
use strict;
use IPC::Run qw( run timeout ) ;
use File::Basename;
use base qw/Packg/;

# this pkg is a ftp release containing binaries

sub update {
    my $self = shift;

    while ($self->{UPDATED} == -1) {

	last if $self->uptodate();
	$self->update_depend(); # update dependencies first

	Packg::verbose "----------------\nHandling package $self->{NAME}\n----------------";

	$self->download(); # download sources
	$self->install(); # postprocess
    }
}
1;
