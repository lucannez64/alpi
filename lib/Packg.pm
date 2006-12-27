package Packg;
use strict;
use IPC::Run qw( run timeout ) ;
use File::Basename;

# super class of each package

our %package_list;
our $config;
our %LENV;

# TODO a simplifier:
sub ini
{
    my ($conf, $LENV) = @_;
    $config = $conf;
    %LENV = %$LENV;
}

# create and return object Packg 
sub new
{
    my ($class, $fields) = @_;
    my $self = bless $fields, $class;
    $self->{UPDATED} = -1;

    return $self;
}


# TODO changer verbose
sub verbose {
    main::verbose (@_);
}


# create pkg and add it to package_list
sub register
{
    my($fields) = @_;
    my $class = 'Packg';
    $class .= '::'.${%$fields}{TYPE} if (${%$fields}{TYPE});

    # create and register
    $package_list{${%$fields}{NAME}} = $class->new($fields);
}

sub cmd 
{
    my ($self, %info) = @_;

    verbose "\t$info{msg}" if (defined  $info{msg});
    my $cmd = $info{cmd};
    my $options = $info{options} || [];
    my @linux32 = ();
    push(@linux32,'linux32') if ($config->linux32);

    my $out = '';

    # TODO passer LOG en arg
    my $ok = run [@linux32,$cmd,@$options], '>', \$out,'2>',\*main::LOG;
    print( main::LOG $out);

    if (!$ok) {
	#$self->{UPDATED} = 0;
	return 0 if ($cmd eq 'pkg-config' || $cmd eq 'dyalog-config'); # don't exit on this error
	warn "\n$self->{NAME} not installed\n",
	     "Check ", $config->prefix , "/install.log for details\n";
	exit;
    }

    return $out;
}

# download tarball from ftp
sub fetch_from_ftp {
    my $self = shift;
    my $url;
    if ($self->{FTP}){
	$url = $self->{FTP};
    }
    else {
	print STDERR "cannot fetch from FTP: no FTP address provided in main file\n";
	return 0;
    }
    my $local = basename($url);
    my $localdir = basename($local,'.tar.gz');
    
    # fetch tarball unless it is already there
    unless (-e $local) {
	$self->cmd( msg => "fetching online",
		    cmd => "wget",
		    # last option to be able to download from gforge
		    options => [$url, "--no-check-certificate"] 
		    );
    }
    
    # remove directory (otherwise there is a pb with rename, and if previous 
    # version was fetched from svn, .svn/ needs to be deleted anyway)
    if (-d $self->{NAME}) {
	system "rm -rf $self->{NAME}\n"; # TODO do not use system
    }

    # untar
    $self->cmd( msg => "untar",
		cmd => "tar",
		options => ["xzvf","$local"]
		);
    
    # just keep the package name (without the version number)
    if ($localdir ne $self->{NAME}) {
	rename($localdir, $self->{NAME})
	    or warn "can't rename\n";
    }
    chdir $self->{NAME};
}

# svn checkout: download sources
# the developper gforge name is specified in doit.pl
# the developper can specify a svn revision number in doit.pl
sub fetch_from_svn {
    my $self = shift;
    my $dev = $config->gforge_user;

    # revision: number specified by the developper or last revision (HEAD)
    my $rev = '-r';
    if (exists $self->{REVISION}) {
	$rev .= "$self->{REVISION}";
    }
    else {
	$rev .= 'HEAD';
    }

    # if there is no working copy, then checkout
    if (!-d "$self->{NAME}/.svn/") {

	# remove directory if previous version was fetched from ftp
	# (if pkg directory exists and there is no .svn/ directory in it,
        # then it means the previous version was fetched from ftp)
	# TODO : do not use system() !
	system "rm -rf $self->{NAME}\n" if (-d $self->{NAME});

	if ( $self->cmd( msg => "fetching from svn",
			 cmd => 'svn',
			 options => [qw/co /, $rev, "svn+ssh://".$dev."@".$self->{SVN}, $self->{NAME}] ) 
	     eq '0' ) {
	    
	    print STDERR "cannot fetch from svn: check gforge name or ssh key\n";
	    return 0;
	}

	chdir $self->{NAME};
    }

    # else update
    elsif (-d "$self->{NAME}/.svn/"){ 
	chdir $self->{NAME};	
	$self->cmd( msg => "updating from svn",
		    cmd => 'svn',
		    options => [qw/up ./, $rev]
		    );
    }
}

# download sources, returns true if ok
sub download
{
    my $self = shift;

    chdir $config->src;

    if ($config->gforge_user && $self->{SVN}){
	$self->fetch_from_svn;
    }
    else {
	die "There is no release for this package." if (!$self->{FTP});
	$self->fetch_from_ftp;
    }
}

# postprocess
sub bininstall 
{
    my ($self, @binaries) = @_;

    foreach my $binary (@binaries) {
	$self->cmd( msg => "install $binary",
		    cmd => 'install',
		    options => ["$binary","$LENV{BINDIR}/$binary"]
		    );
	}
}

# postprocess
sub pkgshareinstall 
{
    my ($self, @files) = @_;

    my $pkgsharedir = "$LENV{SHAREDIR}/$self->{NAME}";
    mkdir $pkgsharedir;

    foreach my $file (@files) {
	$self->cmd( msg => "install $file",
		    cmd => 'install',
		    options => ["$file","$pkgsharedir/$file"]
		    );
	}
}

sub update_conf 
{
    ## done in parserd
    my $self = shift;

    my $conffile = "$LENV{ETC}/parserd.conf";
    open(CONF,">>$conffile") || die "can't postprocess $conffile: $!";
    my $port = $config->port;
    my $user = $config->user;
    my $group = $config->group;
    print CONF <<EOF;

## Local options
port = $port
user = $user
group = $group
log_file = $LENV{VAR}/log/parserd.log
pid_file = $LENV{VAR}/run/parserd.pid
path  = $LENV{BINDIR}
path  = /usr/local/bin
path  = /usr/ucb

EOF
}

# update dependencies of this pkg before updating it
sub update_depend 
{
  my $self = shift;

  foreach my $dep ( sort keys %{$self->{DEPEND}} ) {
      $package_list{$dep}->update();
  }
}

# return version number
sub version
{
    my $self = shift;

    my $cmd = @{$self->{VERSION}}[1];
    my @options = split (/ /, @{$self->{VERSION}}[2]);

    return 0 if ((!-x "/usr/bin/$cmd") && (!-x $Packg::LENV{BINDIR}."/$cmd") ) ;
    my $version = $self->cmd( cmd     => $cmd,
			      options => [ @options ]);
    chomp $version;

    ($version) = ( $version =~ m/(\d[\.\d]*)/ ) if ($version =~ m/^\D/); # extract version number

    return $version if($version);
    return 0;
}

# checks if package is already installed
# returns 1 if up to date, else returns 0
sub uptodate
{
    my $self = shift;

    return 0 if ($config->force && !$self->{NONLOCALDEP});

    # check version
    my $version;

    if (exists $self->{VERSION}) {

	$version = $self->version();
	return 0 if (!$version);
	my @newversion  = split /\./, ${$self->{VERSION}}[0];
	my @instversion = split /\./, $version;
	
	foreach my $num (@newversion) {
	    my $inst = shift @instversion;
	    return 0 if ($num > $inst);
	}
    }

    # check if a file is missing
    elsif (exists $self->{INSTALLED}) {
	my $installed = 1;
	foreach my $file (@{$self->{INSTALLED}}) {
	    if (!-e "/usr/$file") {
		$installed = 0;
		last;
	    }
	}
	unless ($installed) {
	    foreach my $file (@{$self->{INSTALLED}}) {
		return 0 if (!-e "$LENV{PREFIX}/$file");
	    }
	}
    }
    else {
	return 0;
    }

    my $uptodate = "$self->{NAME} is up to date";
    $uptodate   .= " ($version)" if ($version);
    verbose $uptodate unless $config->dependencies;
    $self->{UPDATED} = 1;
    return 1;
}

# preprocess, make, make install, postprocess
sub install 
{
    my $self = shift;

    $self->{PREPROCESS}->() if ( $self->{PREPROCESS} );

    # make, make install
    if (-f "Makefile") {
	$self->cmd( msg => "make", cmd => 'make');
	$self->cmd( msg => "install", cmd => 'make', options => ['install']);
    }

    if ($self->{POSTPROCESS}) {

	while ( my ($process, $args) = each( %{$self->{POSTPROCESS}} ) ) {

	    # TODO simplifier 
	    if    ($process eq 'bininstall') {
		$self->bininstall(@$args);
	    }
	    elsif ($process eq 'pkgshareinstall') {
		$self->pkgshareinstall(@$args);
	    }
	    elsif ($process eq 'cmd') {
		$self->cmd(%$args);
	    }
	    elsif ($process eq 'update_conf') {
		$self->update_conf();
	    }
	    elsif ($process eq 'register_parsers') {
		$self->cmd(msg => 'register parsers',
			   cmd => 'register_parsers',
			   options => [qw/-a parserd.conf/, "$LENV{ETC}/parserd.conf"]
			   );
	    }
	}
    }

    chdir "$config->prefix/";
    $self->{UPDATED} = 1;   
    verbose "done";
}
1;
