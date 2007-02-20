package Packg::Syntax;

use strict;
use File::Basename;
use base qw/Packg/;

sub install {
    my $self = shift;
    
    unless (-r 'done_liens') {
	$self->cmd( msg => 'Faire_les_liens_dans_SYNTAX',
		    cmd => './Faire_les_liens_dans_SYNTAX'
		    );
	system('touch done_liens');
    }

    system("cp PARTAGE/syntax.m4 $Packg::LENV{ACLOCAL}/syntax.m4");

    chdir($Packg::LENV{sx});

    $self->cmd( msg => 'make supermake',
		cmd => 'make',
		options => [qw/-f supermake/]
		);
    $self->cmd( msg => 'make nickel chrome 1',
		cmd => 'make',
		options => [qw/nickel chrome -f hypergenese/]
		);
    $self->cmd( msg => 'make nickel chrome 2',
		cmd => 'make',
		options => [qw/nickel chrome -f hypergenese/]
		);
}
1;
