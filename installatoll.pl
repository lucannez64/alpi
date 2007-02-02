#!/usr/bin/perl -w
use strict;
use AppConfig qw/:argcount :expand/;

use lib::Packg;
use lib::Packg::Perl;
use lib::Packg::Autotools;
use lib::Packg::Syntax;
use lib::Packg::Binary;

use CPAN;

# read configuration file / parse command line arguments
my $config = AppConfig->new(
                            "verbose!"      => {DEFAULT => 1},
			    "prefix=f"      => {DEFAULT => "$ENV{HOME}/exportbuild"},
			    "src=f"         => {DEFAULT => "$ENV{HOME}/exportbuild/src"},
			    "aclocal=f"     => {DEFAULT => "aclocal-1.9"},
			    "archive=f"     => {DEFAULT => "frmgchain"},
			    "package=s@ "   => {DEFAULT => []}, 
			    "vardir=f"      => {DEFAULT => "/tmp/exportbuild"},
			    "run!"          => {DEFAULT => 1},
			    "linux32!"      => {DEFAULT => 0},
			    "port=s"        => {DEFAULT => 9043},
			    "user=s"        => {DEFAULT => ''},
			    "group=s"       => {DEFAULT => 'atoll'},
			    "gforge_user=s" => {DEFAULT => ''}, # for svn+ssh
			    "makedist=s@ "  => {DEFAULT => []},
			    "force!"        => {DEFAULT => 0},
			    "dependencies!" => {DEFAULT => 0}, # list missing dependencies
			    "version!"      => {DEFAULT => 0},
			    "skip_cpan!"    => {DEFAULT => 0}, # skip cpan connection/update
			    "project!"      => {DEFAULT => 0}, # give project name for ATOLL packages
                           );

my $conffile = 'install.conf';

my @SAVEDARGS=@ARGV;

if (@ARGV && $ARGV[0] =~ m/^--config/) {
    shift @ARGV;
    $conffile = shift @ARGV;
    print STDERR "USING config file $conffile\n";
}

if (-r $conffile) {
    $config->file("$conffile")
	|| die "can't open or process configuration file $conffile";
}
#print "\ninc\n\n", sort keys %INC, "\n\n";
$config->args();

my $prefix      = $config->prefix;
#my $src         = $config->src;
my $src         = "$prefix/src";
my $vardir      = $config->vardir;
my $perlversion = sprintf("%vd",$^V);
my $atollftp    = "ftp://ftp.inria.fr/INRIA/Projects/Atoll/Eric.Clergerie";
my $atollsvn    = "scm.gforge.inria.fr/svn";
my $graphviz    = 0;
my %LENV;
my $setenv_script;
my $parserd_service_script;

initenv();

print STDERR "prefix=$prefix\n";


# open log file
open(LOG,">install.log") || die "can't open log: $!";
my $date = `date`;
chomp $date;
verbose(<<EOF);
Running $0 @SAVEDARGS
$date
----------------------------------
EOF

# print information for the user and write it in log file
sub verbose {
  return unless $config->verbose;
  print STDERR @_, "\n";
  print LOG @_,"\n";
}


# create directories
mkdir "$prefix";
mkdir "$vardir";
chdir "$vardir";

foreach my $dir (qw{var var/log var/run}) {
    mkdir $dir;
}
chdir "$prefix";

foreach my $dir (qw{share share/aclocal lib bin sbin etc etc/init.d}) {
    mkdir $dir;
}
mkdir $src;



#initialize global variables in module Packg
Packg::ini($config, \%LENV);

#define objects types (defines the way they will be compiled)
my $autotools = 'Autotools';
my $perl      = 'Perl';
my $binary    = 'Binary';

my $lingwb    = 'ATOLL Linguistic Workbench';
my $mgkit     = 'Metagrammar Toolkit';

# create and register ATOLL packages:

# project DyALog
#################################################################

Packg::register( { NAME        => 'DyALog',
		   TYPE        => $autotools,
		   # PB with release because of incompatibility with gcc
		   FTP         => "$atollftp/DyALog/DyALog-1.11.2.tar.gz",
		   SVN         => "$atollsvn/dyalog/DyALog/trunk",
		   CONFIGURE   => ["--includedir=/usr/lib"],
		   PROJECT     => 'dyalog',
		   DEPEND      => { 'gc6.6'  => 1,
				    #flex     => 1,
				    #byacc    => 1,
				    #texinfo  => 1
				},
		   INSTALLED   => ["bin/dyacc",
				   "bin/dyalog",
				   "bin/dyalog-config",
				   "bin/dyalog-template",
				   "bin/automake-dyalog",
				   "share/aclocal/dyalog.m4"],
		   VERSION     => ["1.11.2", "dyalog-config", "--version"],
		   CPAN        => ['Test::Cmd'] ## optional
	       });

Packg::register( { NAME        => 'dyalog-xml',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/dyalog-xml-1.0.2.tar.gz",
		   SVN         => "$atollsvn/dyalog/dyalog-xml/trunk",
		   #CONFIGURE   => ["--includedir=/usr/lib"],
		   PROJECT     => 'dyalog',
		   DEPEND      => { DyALog  => 1,
				    libxml2 => 1,
				    },
		   INSTALLED   => ["lib/DyALog/dyalog-xml"],
		   VERSION     => ["1.0.2", "dyalog-config", "--pkg=dyalog-xml --version"],
	       });

Packg::register( { NAME        => 'dyalog-sqlite',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/dyalog-sqlite-1.0.0.tar.gz",
		   SVN         => "$atollsvn/dyalog/dyalog-sqlite/trunk",
		   PROJECT     => 'dyalog',
		   DEPEND      => { DyALog   => 1,
				    'sqlite' => 1,
				},
		   INSTALLED   => ["lib/DyALog/dyalog-sqlite"],
		   VERSION     => ["1.0.0", "dyalog-config", "--pkg=dyalog-sqlite --version"],
	       });


# project ATOLL Linguistic Workbench
#################################################################

Packg::register( { NAME        => 'lexed',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/lexed-4.7.tar.gz",
		   SVN         => "$atollsvn/lingwb/lexed/trunk",
		   PROJECT     => $lingwb,
 		   INSTALLED   => ["bin/lexed",
 				   "bin/lexed-config",
				   "include/liblexed.h",
				   "share/aclocal/lexed.m4",],
		   VERSION     => ["4.6", "lexed-config", "--version"],
	       });

Packg::register( { NAME        => 'sxpipe',
		   TYPE        => $autotools,
		   FTP         => "ftp://ftp.inria.fr/INRIA/Projects/Atoll/Benoit.Sagot/sxpipe-1.0.0.tar.gz",
		   SVN         => "$atollsvn/lingwb/sxpipe/trunk",
		   PROJECT     => $lingwb,
		   DEPEND      => { sxspell       => 1,
				    text2dag      => 1,
				    lingpipe      => 1,
				    'sxpipe-data' => 1,
				},
		   CONFIGURE   => ["--with-lefffdir=$LENV{SHAREDIR}/lefff"],
		   INSTALLED   => ["bin/sxpipe", "share/sxpipe"],
		   VERSION     => ["1.0.0", "pkg-config", "--modversion sxpipe"],
	       });

Packg::register( { NAME        => 'sxpipe-data',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/sxpipe-data-1.0.1.tar.gz",
		   SVN         => "$atollsvn/lingwb/sxpipe-data/trunk",
		   PROJECT     => $lingwb,
		   INSTALLED   => ["share/sxpipe-data/bibliographic_references.txt",
				   "share/sxpipe-data/biotimabr",
				   "share/sxpipe-data/scientific_names.txt"],
	       });

Packg::register( { NAME        => 'Lingua-Matcher',
		   TYPE        => $perl,
		   #FTP TODO : release
		   SVN         => "$atollsvn/lingwb/Lingua-Matcher/trunk",
		   PROJECT     => $lingwb,
		   CPAN        => ['Regexp::Assemble'],
		   INSTALLED   => ["lib/perl5/site_perl/$perlversion/Lingua/Matcher.pm"],
		   #VERSION     => ["0.1", "Lingua::Matcher"],
	       });

Packg::register( { NAME        => 'forest_utils',
		   TYPE        => $perl,
		   FTP         => "$atollftp/TAG/forest_utils-0.08.tar.gz",
		   SVN         => "$atollsvn/lingwb/forest_utils/trunk",
		   PROJECT     => $lingwb,
		   CPAN        => [ 'Getopt::Mixed',
				    'XML::Parser',
				    'XML::Generator',
				    'Data::Dumper',
				    'Parse::RecDescent',
				    ],
		   INSTALLED   => ["bin/forest_convert.pl"],
		   VERSION     => ["0.08", "Forest"],
	       });

Packg::register( { NAME        => 'parserd',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/parserd-2.1.4.tar.gz",
		   SVN         => "$atollsvn/lingwb/parserd/trunk",
		   PROJECT     => $lingwb,
		   DEPEND      => { 'forest_utils' => 1 },
		   CPAN        => [ 'IO::Socket',
				    'AppConfig',
				    'Net::Server',
				    'CGI',
				    'IPC::Run',
				    'IPC::Open2',
				    'IPC::Open3',
				    'ExtUtils::configPL'],
		   POSTPROCESS => { update_conf    => 1 },
		   CONFIGURE   => ["--with-modperldir=$LENV{MODPERLDIR}",
				   "--with-cgidir=$LENV{CGIDIR}",
				   "--with-initdir=$LENV{INITDIR}",
				   "--localstatedir=$LENV{VAR}"],
		   INSTALLED   => ["bin/parser_client",
				   "sbin/parserd",
				   "sbin/parserd_service",
				   "share/parserd",
				   ],
		   VERSION     => ["2.1.4", "pkg-config", "--modversion parserd"], 
	       });

Packg::register( { NAME        => 'sxspell',
		   TYPE        => $binary,
		   #FTP         => "https://gforge.inria.fr/frs/download.php/1065/sxspell-1.1.0.tar.gz",
		   FTP         => "$atollftp/TAG/sxspell-1.0.0.2006-06-16.tar.gz",
		   #SVN         => "$atollsvn/lingwb/sxspell/trunk",
		   PROJECT     => $lingwb,
# 		   DEPEND      => { lefff           => 1,
# 				    syntax          => 1,
# 				}, 
# 		   CONFIGURE   => ["--with-lefffdir=$LENV{SHAREDIR}/lefff",
# 				   "--with-syntaxdir=$LENV{sx}",
# 				   "--with-syntaxver=$LENV{sxV}",
# 				   ],
		   POSTPROCESS => { bininstall      => ["ieme.out", "named_entity.out", "sxspeller.out"],
				    pkgshareinstall => ["pctabr"]
				    },
		   INSTALLED   => ["bin/sxspeller.out",
				   "bin/ieme.out",
				   "bin/named_entity.out",
				   "share/sxspell/pctabr",],
	       });

Packg::register( { NAME        => 'text2dag',
		   TYPE        => $binary,
		   FTP         => "$atollftp/TAG/text2dag-1.0.0.2006-06-16.tar.gz",
		   #SVN         => "$atollsvn/lingwb/text2dag/trunk",
		   PROJECT     => $lingwb,
# 		   DEPEND      => { lefff        => 1,
# 				    syntax       => 1, 
# 				},
# 		   CONFIGURE => ["--with-lefffdir=$LENV{SHAREDIR}/lefff",
# 				 "--with-syntaxdir=$LENV{sx}",
# 				 "--with-syntaxver=$LENV{sxV}"
# 				 ],
		   POSTPROCESS => { bininstall   => ["text2dag.out", "unfold_dag.out"] },
		   INSTALLED   => ["bin/text2dag.out",
				   "bin/unfold_dag.out"],
	       });

Packg::register( { NAME        => 'lingpipe',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/lingpipe-0.2.tar.gz",
		   SVN         => "$atollsvn/lingwb/lingpipe/trunk",
		   PROJECT     => $lingwb,
		   INSTALLED   => ["bin/lingpipe",
				   "bin/lingpiped",
				   "share/lingpipe/lingpipe.xsl",
				   ],
		   VERSION     => ["0.2", "pkg-config", "--modversion lingpipe"],
		   });


# project Metagrammar Toolkit
#################################################################

Packg::register( { NAME        => 'mgcomp',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/mgcomp-1.4.1.tar.gz",
		   SVN         => "$atollsvn/mgkit/mgcomp/trunk",
		   PROJECT     => $mgkit,
		   DEPEND      => { DyALog => 1 },
		   INSTALLED   => ["bin/mgcomp"],
		   VERSION     => ["1.4.1", "pkg-config", "--modversion mgcomp"],
	       });

Packg::register( { NAME        => 'mgtools',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/mgtools-2.0.0.tar.gz",
		   SVN         => "$atollsvn/mgkit/mgtools/trunk",
		   PROJECT     => $mgkit,
		   DEPEND      => { libxml2 => 1 },
		   INSTALLED   => ["share/aclocal/mgtools.m4"],
		   VERSION     => ["2.0.0", "mgtools-config", "--version"],
	       });

Packg::register( { NAME        => 'frmg',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/frmg-1.0.2.tar.gz",
		   SVN         => "$atollsvn/mgkit/frmg/trunk",
		   PROJECT     => $mgkit,
		   CONFIGURE   => ["--with-modperldir=$LENV{MODPERLDIR}"],
		   DEPEND      => { DyALog          => 1,
				    'dyalog-xml'    => 1,
				    'dyalog-sqlite' => 1,
				    mgcomp          => 1,
				    mgtools         => 1,
				    'lefff-frmg'    => 1,
				    'tag_utils'     => 1,
				    'parserd'       => 1,
				    'forest_utils'  => 1,
				    'libxslt'       => 1,
				},
		   POSTPROCESS => { 'register_parsers' => 1},
		   INSTALLED   => ["share/frmg"],
		   VERSION     => ["1.0.2", "pkg-config", "--modversion frmg"], # rev 310
	       });

Packg::register( { NAME        => 'biomg',
		   TYPE        => $autotools,
		   #FTP TODO : release
		   SVN         => "$atollsvn/mgkit/biomg/trunk",
		   PROJECT     => $mgkit,
		   CONFIGURE   => ["--with-modperldir=$LENV{MODPERLDIR}"],
		   DEPEND      => { DyALog           => 1,
				    'dyalog-xml'     => 1,
				    'dyalog-sqlite'  => 1,
				    mgcomp           => 1,
				    mgtools          => 1,
				    'lefff-frmg'     => 1,
				    'tag_utils'      => 1,
				    'parserd'        => 1,
				    'forest_utils'   => 1,
				    'libxslt'        => 1,
				    'Lingua-Matcher' => 1,
				},
		   POSTPROCESS => { 'register_parsers' => 1},
		   INSTALLED   => ["share/biomg"],
		   VERSION     => ["0.0.1", "pkg-config", "--modversion biomg"], 
	       });

Packg::register( { NAME        => 'tag_utils',
		   TYPE        => $perl,
		   FTP         => "$atollftp/TAG/tag_utils-1.11.tar.gz",
		   SVN         => "$atollsvn/mgkit/tag_utils/trunk",
		   PROJECT     => $mgkit,
		   CPAN        => [ 'Getopt::Mixed',
				    'XML::Parser',
				    'DBI', 
				    'XML::Generator',
				    'Parse::Yapp',
				    'Data::Grove',
				    ],
		   INSTALLED   => ["bin/tag_converter"],
		   VERSION     => ['1.11', 'TAG'],
		   });


# project Alexina
#################################################################

Packg::register( { NAME        => 'alexina-tools',
		   TYPE        => $autotools,
		   #FTP TODO : release
		   SVN         => "$atollsvn/alexina/alexina-tools/trunk",
		   PROJECT     => 'Alexina',
		   DEPEND      => { lexed => 1 },
		   INSTALLED   => ["share/alexina-tools",
				   "share/aclocal/alexina.m4"],
	           });

Packg::register( { NAME        => 'lefff',
		   TYPE        => $autotools,
		   #FTP TODO : release
		   SVN         => "$atollsvn/alexina/lefff/trunk",
		   CONFIGURE   => ["--with-alexinatoolsdir=$LENV{SHAREDIR}/alexina-tools"],
		   PROJECT     => 'Alexina',
		   DEPEND      => { 'alexina-tools' => 1,
				    lexed => 1 ,
				    },
		   INSTALLED   => ["share/lefff"],
	           });

Packg::register( { NAME        => 'lefff-frmg',
		   TYPE        =>  $autotools,
		   #FTP
		   SVN         => "$atollsvn/alexina/lefff-frmg/trunk",
		   CONFIGURE   => ["--with-lefffdir=$LENV{SHAREDIR}/lefff"],
		   PROJECT     => 'Alexina',
		   DEPEND      => { lexed => 1,
				    lefff => 1,
				    },
		   INSTALLED   => ["lib/lefff-frmg"],
		   VERSION     => ["0.1", "pkg-config", "--modversion lefff-frmg"],
	           });


# SYNTAX
#################################################################

# Packg::register( { NAME        => 'syntax',
# 		   TYPE        => 'Syntax',
# 		   FTP         => "$atollftp/TAG/syntax.tar.gz",
# 		   SVN         => "$atollsvn/syntax/trunk",
# 		   REVISION    => 159,
# 		   PROJECT     => 'syntax',
# 		   INSTALLED   => ["share/aclocal/syntax.m4"],
# 	       });



# non local dependencies
#################################################################

Packg::register( { NAME        => 'gc6.6',
		   TYPE        => $autotools,
		   NONLOCALDEP => 1,
		   FTP         => "http://www.hpl.hp.com/personal/Hans_Boehm/gc/gc_source/gc6.6.tar.gz",
		   # CONFIGURE => ["--includedir=$LENV{INCLUDEDIR}/gc"]
		   INSTALLED   => ["lib/libgc.la",
				   "include/gc"],

	       });

Packg::register( { NAME        => 'sqlite',
		   NONLOCALDEP => 1,
		   TYPE        => $autotools,
		   FTP         => 'http://www.sqlite.org/sqlite-3.3.6.tar.gz',
		   CONFIGURE   => ['--disable-tcl'],
 		   INSTALLED   => ["lib/libsqlite3.la",
 				   "include/sqlite3.h",
				   "bin/sqlite3"],
		   VERSION     => ["3.3.4", "sqlite3", "-version"],
	       });

Packg::register( { NAME        => 'libxml2',
		   NONLOCALDEP => 1,
		   TYPE        => $autotools,
		   FTP         => 'ftp://fr.rpmfind.net/pub/libxml/libxml2-2.6.26.tar.gz'  ,
		   INSTALLED   => ["lib/libxml2.la", 
				   "include/libxml2/libxml/",
				   "bin/xml2-config",
				   "share/aclocal/libxml.m4"],
		   VERSION     => ["2.6.23", "xml2-config", "--version"],
	       });

Packg::register( { NAME        => 'libxslt',
		   NONLOCALDEP => 1,
		   TYPE        => $autotools,
		   FTP         => 'ftp://fr.rpmfind.net/pub/libxml/libxslt-1.1.17.tar.gz',
		   INSTALLED   => ["lib/libxslt.la",
				   "include/libxslt",
				   "bin/xslt-config",
				   "share/aclocal/libxslt.m4"],
		   VERSION     => ["1.1.9", "xslt-config", "--version"],
	       });

Packg::register( { NAME        => 'graphviz',
		   NONLOCALDEP => 1,
		   TYPE        => $autotools,
		   FTP         => 'http://www.graphviz.org/pub/graphviz/ARCHIVE/graphviz-2.8.tar.gz',
		   INSTALLED   => ["bin/dot"],
		   #VERSION     => ['2.8', 'dot', '-V'],
	       });

# INSTALLATOLL dependencies (if script is run by developper)
#################################################################

Packg::register( { NAME        => 'pkg-config',
		   ATOLLDEP    => 1,
 		   NONLOCALDEP => 1,
		   TYPE        => '',
 		   VERSION     => ["0.15", "pkg-config", "--version"],
 	       });

Packg::register( { NAME        => 'autoconf',
		   ATOLLDEP    => 1,
 		   NONLOCALDEP => 1,
		   TYPE        => '',
 		   VERSION     => ["2.59", "autoconf", "--version"],
 	       });

Packg::register( { NAME        => 'libtool',
		   ATOLLDEP    => 1,
 		   NONLOCALDEP => 1,
		   TYPE        => '',
 		   VERSION     => ["1.5", "libtool", "--version"],
 	       });

Packg::register( { NAME        => 'automake',
		   ATOLLDEP    => 1,
 		   NONLOCALDEP => 1,
		   TYPE        => '',
 		   VERSION     => ["1.9", "automake", "--version"],
 	       });


#################################################################





# option dependencies
# list dependencies
if ($config->dependencies) {

    my @packages = @{$config->package};
    @packages = sort keys(%Packg::package_list) unless (@packages);
    
    # required Perl modules
    print join("\n", cpan_dependencies(@packages)), "\n\n";
    
    # print non local dependencies
    check_nonlocaldep(@packages);

    exit;
}

# print required non local dependencies
sub check_nonlocaldep {

    foreach my $package (@_) {
	my $pkg = $Packg::package_list{$package};

	
	next if ($pkg->{DEPCHECK});
	next if ($pkg->{ATOLLDEP} && !$config->gforge_user);

	check_nonlocaldep( keys %{$pkg->{DEPEND}} ) if $pkg->{DEPEND};

	if ($pkg->{NONLOCALDEP} && !$pkg->uptodate()) {
	    my $dep = $pkg->{NAME};
	    $dep .= ' '.${$pkg->{VERSION}}[0] if $pkg->{VERSION};
	    print $dep, "\n";
	}
	$pkg->{DEPCHECK} = 1;
    }

}

# option version
# print versions of atoll packages
if ($config->version) {

    my @packages = @{$config->package};
    @packages = sort keys(%Packg::package_list) unless (@packages);

    foreach my $package (@packages) {
	if(!exists $Packg::package_list{$package}) {
	    verbose "Package $package does not exist.";
	    die;
	}
	else {
	    my $pkg = $Packg::package_list{$package};
	    next if ($pkg->{NONLOCALDEP}); # only print versions of atoll pkg
	    if (exists $pkg->{VERSION}) {
		my $version = $pkg->version();
		verbose $pkg->{NAME}, " $version" if ($version) ;
	    }
	}
    }
    exit;
}

if ($config->project) {

    my @packages = sort keys (%Packg::package_list);

    foreach my $pkg_name (@packages) {
	my $pkg = $Packg::package_list{$pkg_name};
	print $pkg->{NAME}, " => ", $pkg->{PROJECT}, "\n"
	    if (!$pkg->{NONLOCALDEP} && $pkg->{PROJECT});
    }

    exit;
}

# check dependencies of this script
# print message to user and exit if a dependency is missing or not up to date
sub check_atoll_dep {
    my @packages = values (%Packg::package_list);
    my $message = '';
    foreach my $pkg (@packages) {
	if ($pkg->{ATOLLDEP}) {
	    $message .= "$pkg->{NAME} @{$pkg->{VERSION}}[0]\n" if (!$pkg->uptodate) ;
	}
    }
    if ($message) {
	print "In order to run $0 you need:\n", $message;
	exit;
    }

    my $autoconf = $Packg::package_list{autoconf};
    if ($autoconf->version eq '2.59') {
	my $lexed = $Packg::package_list{lexed};
	$lexed->{REVISION} = '1076';
    }
    
}

# run install
if ($config->run) {
    check_atoll_dep() if ($config->gforge_user);
    emit_setenv_script();
    update();
    verbose "\nThe ATOLL linguistic processing chain is installed under $prefix.\n";
    verbose("\n**** Please source $setenv_script before using packages");
    verbose("**** Please run $parserd_service_script to start/stop parserd server");
    verbose("**** Type 'svn update' to update this local installation.");
}
close(LOG);



##############################
# install or update packages #
##############################
sub update {

    # install packages specified in config file / passed as args
    # or install all packages if no args
    my @packages = @{$config->package};
    @packages = sort keys(%Packg::package_list) unless (@packages);

    update_cpan_modules(@packages) unless ($config->skip_cpan); # cpan dependencies

    foreach my $package (@packages) {
	if(!exists $Packg::package_list{$package}) {
	    verbose "\nPackage '$package' does not exist...\n";
	    die;
	}
	else {
	    $Packg::package_list{$package}->update()
		if ($Packg::package_list{$package}->{TYPE});
	}
    }

    build_graph(@packages) if $graphviz;
}

sub update_cpan_modules {
    my @packages = @_;
    my @modules;

    foreach my $mod_name (cpan_dependencies(@packages)) {
	push (@modules, CPAN::Shell->expand("Module",$mod_name));
    }

    # build the graph of dependencies
    # pb: GraphViz.pm can only be installed if GraphViz is installed
    my $gv = $Packg::package_list{graphviz};
    if ($gv->uptodate()) {
	push(@modules, "GraphViz"); 
	$graphviz = 1;
    }
    if (@modules >= 1) {
	# configure CPAN to install packages locally

	CPAN::Shell->o("conf", ("make_arg", 
				"-I$prefix | tee -a $prefix/cpan.log") );
	CPAN::Shell->o("conf", ("make_install_arg", 
				"-I$prefix | tee -a $prefix/cpan.log") );
	CPAN::Shell->o("conf", ("makepl_arg", 
				"install_base=$prefix
PREFIX=$prefix
LIB=$prefix/lib
INSTALLPRIVLIB=$prefix/lib
INSTALLARCHLIB=$prefix/lib/arch
INSTALLSITEARCH=$prefix/lib/arch
INSTALLSITELIB=$prefix/lib
INSTALLSCRIPT=$prefix/bin 
INSTALLBIN=$prefix/bin
INSTALLSITEBIN=$prefix/bin 
INSTALLMAN1DIR=$prefix/man/man1 
INSTALLSITEMAN1DIR=$prefix/man/man1 
INSTALLMAN3DIR=$prefix/man/man3 
INSTALLSITEMAN3DIR=$prefix/man/man3 | tee -a $prefix/cpan.log"));
	  
# pb: modules installed under lib/perl5/
# not under lib/perl5/site_perl/<perlversion>/

	# don't ask if there are module prerequisites
	CPAN::Shell->o("conf", ("prerequisites_policy", "follow")); 
	CPAN::Shell->install(@modules);
    }
    print "\n----------------------------------\n\n";
}

# put cpan dependencies in an array
sub cpan_dependencies {

    #my @modules = qw/List::Compare XML::Twig IO::Tty Lingua::Features Data::Compare Clone/;
    my @mod_list;

    foreach my $package (@_) {

	my $pkg = $Packg::package_list{$package};
	next if($pkg->{CPANCHECK});

	push (@mod_list, cpan_dependencies( keys %{$pkg->{DEPEND}} )) if ( $pkg->{DEPEND} );
	push (@mod_list, @{$pkg->{CPAN}}) if ( $pkg->{CPAN} );

	$pkg->{CPANCHECK} = 1;
    }

    # remove duplicate entries
    my %new_list = ();
    return grep {!$new_list{$_}++} sort @mod_list;
}


# build the graph of dependencies
sub build_graph {

    my @packages = @_;

    require GraphViz;

    my $g = GraphViz->new(node => { shape    => 'box', 
				    color    => 'lightblue', 
				    style    => 'setlinewidth(2)',
				    height   => '0.4',
				    width    => '0.5',
				    fontname => 'Courier',
				    fontsize => '11.0'
				},
			  #width  => '14',
			  #height => '6'
			  );
    
    addnodes($g, @packages);
    $g->as_gif($config->src."/ATOLL.gif");
}

# add nodes to the graph
sub addnodes {
    my ($g, @packages) = @_;

    foreach my $pkgname (@packages) {

	my $pkg = $Packg::package_list{$pkgname};
	next if ($pkg->{NODE} || $pkg->{ATOLLDEP});

	if ($pkg->{NONLOCALDEP}) {
	    $g->add_node($pkgname, color => 'darkseagreen3'); 
	}
	elsif ($pkg->{TYPE} eq $perl) {
	    $g->add_node($pkgname, color => 'gold'); 
	}
	elsif ($pkg->{TYPE} eq $binary) {
	    $g->add_node($pkgname, color => 'darkorange'); 
	}

	$pkg->{NODE} = 1;

	my @dep = keys %{$pkg->{DEPEND}};
	addnodes($g, @dep);
	foreach my $dep (@dep) {
	    $g->add_edge($dep => $pkgname, color => 'deepskyblue3');
	}
    }
}

# initialize environment
sub initenv {

    %LENV = (
	     PREFIX          => "$prefix",
	     BINDIR          => "$prefix/bin",
	     SBINDIR         => "$prefix/sbin",
	     LIBDIR          => "$prefix/lib",
	     DYALOGLIBDIR    => "$prefix/lib/DyALog",
	     INCLUDEDIR      => "$prefix/include",
	     SHAREDIR        => "$prefix/share",
	     MANDIR          => "$prefix/man",
	     ACLOCAL         => "$prefix/share/aclocal",
	     ETC             => "$prefix/etc",
	     VAR             => "$vardir/var",
	     PERL5LIB        => "$prefix/lib/perl5:$prefix/lib/perl5/site_perl:$prefix/lib/perl5/site_perl/$perlversion:$prefix/share/automake-1.9",
	     PERLDIRV        => "$prefix/lib/perl5/site_perl/$perlversion",
	     CGIDIR          => "$prefix/var/www/cgi-bin",
	     MODPERLDIR      => "$prefix/var/www/perl",
	     INITDIR         => "$prefix/etc/init.d",
	     PKG_CONFIG_PATH => "$prefix/lib/pkgconfig",
	     sx              => "$src/syntax/linux-i386",
	     sxV             => "6.0",
	     sxSRC           => "$src/syntax/"
	     );

    #$ENV{LC_ALL}         = "fr_FR";
    $ENV{LD_RUN_PATH}     = "$LENV{LIBDIR}:$LENV{DYALOGLIBDIR}";
    $ENV{LD_LIBRARY_PATH} = "$LENV{LIBDIR}:$LENV{DYALOGLIBDIR}";
    $ENV{LDFLAGS}         = "-L$LENV{LIBDIR}";
    $ENV{PERL5LIB}        = "$LENV{PERL5LIB}:$ENV{PERL5LIB}";
    $ENV{PATH}            = "$LENV{sx}/bin:$LENV{BINDIR}:$ENV{PATH}";
    $ENV{CPPFLAGS}        = "-I$LENV{INCLUDEDIR}";
    $ENV{PKG_CONFIG_PATH} = $LENV{PKG_CONFIG_PATH};
    $ENV{sx}              = $LENV{sx};
    $ENV{sxV}             = $LENV{sxV};
    $ENV{ACLOCAL}         = "aclocal -I $LENV{ACLOCAL}"; # because option -I is not passed through autoreconf

    #note: $prefix empty at compile time, cannot use it here
    use lib "$ENV{HOME}/exportbuild/lib/perl5/site_perl"; # to be able to check modules versions
    use lib "$ENV{HOME}/exportbuild/lib/perl5"; # to check modules locally installed with cpan
    use lib "$ENV{PERL5LIB}"; # to check installed modules

}

sub emit_setenv_script {
  ## Some of the following paths should not be necessary thanks to libtool
  ## but we just add them in case of !
  my $libpath = join(':',
		       qw{$ATOLL_PREFIX/lib/
			  $ATOLL_PREFIX/lib/DyALog/
			  $ATOLL_PREFIX/lib/DyALog/dyalog-xml
			  $ATOLL_PREFIX/lib/DyALog/dyalog-sqlite
			}
		      );
  my $version = sprintf("%vd",$^V);


  ## setenv script
  $setenv_script = $LENV{SBINDIR}."/setenv.sh";
  open(SCRIPT,">$setenv_script") || die "can't open $setenv_script: $!";
  print SCRIPT <<EOF;
## Source this file or add it to your .bash_profile

## Edit following variable
export ATOLL_PREFIX="$LENV{PREFIX}"

## Following variables should be ok
#export LC_ALL=fr_FR
export LD_RUN_PATH="$libpath:\$LD_RUN_PATH"
export LD_LIBRARY_PATH="$libpath:\$LD_LIBRARY_PATH"
export PATH="\$ATOLL_PREFIX/bin/:\$ATOLL_PREFIX/share/frmg/:\$PATH"
export LDFLAGS="-L\${ATOLL_PREFIX}/lib"
export PERL5LIB="\${ATOLL_PREFIX}/lib/perl5/site_perl/:\${ATOLL_PREFIX}/lib/perl5:\${ATOLL_PREFIX}/lib/perl5/site_perl/$version:\${ATOLL_PREFIX}/share/automake-1.9/:\$PERL5LIB"
export PKG_CONFIG_PATH="\${ATOLL_PREFIX}/lib/pkgconfig:\$PKG_CONFIG_PATH"

EOF
  close(SCRIPT);

  chmod 0755, $setenv_script;
  #verbose("\n**** Please source $setenv_script before using packages");


  ## parserd_service script
  $parserd_service_script = $LENV{SBINDIR}."/parserd_service";
  open(SCRIPT,">$parserd_service_script") || die "can't open $parserd_service_script: $!";
  print SCRIPT <<EOF;
## Source this file or add it to your .bash_profile

## Edit following variable
export ATOLL_PREFIX="$LENV{PREFIX}"

## Following variables should be ok
#export LC_ALL=fr_FR
export LD_RUN_PATH="$libpath:\$LD_RUN_PATH"
export LD_LIBRARY_PATH="$libpath:\$LD_LIBRARY_PATH"
export PATH="\$ATOLL_PREFIX/bin/:\$PATH"
export PERL5LIB="\${ATOLL_PREFIX}/lib/perl5/site_perl/:\${ATOLL_PREFIX}/lib/perl5:\${ATOLL_PREFIX}/lib/perl5/site_perl/$version:\$PERL5LIB"

exec \$ATOLL_PREFIX/sbin/parserd_service \$*
EOF
  close(SCRIPT);

  chmod 0755, $parserd_service_script;
  #verbose("**** Please run $parserd_service_script to start/stop parserd server");
}

=head1 NAME

installatoll.pl -- local install of ATOLL French linguistic processing chain

=head1 SYNOPSIS 	 
  	 
./installatoll.pl [options] 	 
  	 
where the options are 	 
 	 
=over 4 	 
  	 
=item --config=F<file>            (to read a specific config file [default F<install.conf>]) 	 
  	 
=item --vardir=F<path>            [default F</tmp/exportbuild>] 	 
  	 
=item --port=<number>             [default 9043] 	 
  	 
=item --user=<user>               [default ''] 	 
  	 
=item --group=<group>             [default atoll] 	 
  	 
=item --gforge_user=<gforge_user> (to download sources from the svn repository on Gforge) 	 
  	 
=item --package=<package>         (to download a specific package) 	 
  	 
=item --linux32                   (to force 32bit emulation mode on 64bit machines) 	 
  	 
=item --force                     [default 0] 	 
  	 
=item --dependencies              (to list the dependencies needed to run this script) 	 
  	 
=item --version                   (to print versions of Atoll packages) 

=item --skip_cpan		  (to skip installation of CPAN modules)

=item --project                   (to print Gforge project name of each package)
  	 
=back

=head1 DESCRIPTION

B<installatoll.pl> is a tentative Perl script to help users to install
locally the ATOLL French linguistic processing chain based on DyALog,
FRMG, lefff, lefff-frmg, sxpipe. A server of parser is also installed.

B<installatoll.pl> either installs the whole processing chain or only
the packages specified by the user. It first installs the required
Perl modules, retrieving them from the CPAN archive (Comprehensive
Perl Archive Network). Then, for each package, it installs its
dependencies and then the package. The packages are retrieved by FTP
(default) or SVN.

Once the linguistic processing chain is installed, you can view a
graph that shows the different tools installed and their
dependencies. This gif file should be under the source directory
<src>/ [default: <home>/exportbuild/src/]

The B<documentation> for each package installed by B<installatoll.pl>
should be under the directory where the sources of the packages
were downloaded. The default location is
<home>/exportbuild/src/<package>.

You can also find various papers and some documentation on these
pages:

=over 4

=item DyALog                      : http://dyalog.gforge.inria.fr

=item "  "                        : http://atoll.inria.fr/~clerger/DyALog/DyALog.html

=item ATOLL Linguistic Workbench  : http://lingwb.gforge.inria.fr 

=item Metagrammar Toolkit         : http://mgkit.gforge.inria.fr

=item Lefff                       : www.lefff.net

=back

=head1 USING THE FRENCH PROCESSING CHAIN

The server of parser may be started and stopped by the following commands
     <prefix>/sbin/parserd_service start
     <prefix>/sbin/parserd_service stop

The server runs on port specified by the option B<--port> [default 9043] under
identity specified by B<--user> and B<--group>

The server may be directly accessed (with telnet for instance) or
indirectly through the command B<testparser>

      echo "il mange une pomme" | testparser -t - -p <port> -time -stats -d dep [options*]

B<testparser> has many options to visualize the parsing output (as
HTML, XML, raw, dot, ...)

Of course, the parsers may also be directly used, without relying on
the server of parsers. To do that, you first need to setup environment
variables:
      source <prefix>/sbin/setenv.sh

note: the content of F<setenv.sh> may also be directly included in your F<.bash_profile>

Then, something like the following line should work !
      echo "il mange une pomme" |\
      easy.pl |\
      tig_parser ${ATOLL_PREFIX}/share/frmg/smallheader.tag - -forest

To get a graphical view of the forest, try something like
      echo "il mange une pomme" | \
      easy.pl | \
      tig_parser ${ATOLL_PREFIX}/share/frmg/smallheader.tag - -forest |\
      forest_convert.pl -f lp -t dep |\
      dot -Tgif |\
      display

B<forest_convert.pl> (package B<forest_utils>) has many conversion
options, most of them similar to the one used by B<testparser>

=head1 A LINGUISTIC TOOLKIT TO DESIGN GRAMMARS

B<installatoll.pl> installs a linguistic development toolkit to build and
compile your own grammars. The best starting point is to look at the
package B<frmg> (under <prefix>/src/).

A meta-grammar (MG) in format SMG [file extension I<.smg>] may be
edited under Emacs with a syntactic mode provided by B<mg.el> (in
package B<mgtools>). The class hierarchy may be visualized with
B<mgviewer> (packgage B<mgtools>), provided B<uDraw> or B<daVinci> are
installed.

The meta-grammar may then be converted in XML format with B<smg2xml>
(package B<mgtools>) and then to a DyALog format through an XSLT
transformation (see Makefile.am in B<frmg>), file extensions I<.xml>
and I<.mg.pl>.

The meta-grammar in DyALog format can be compiled with B<mgcomp>
(package B<mgcomp>) into a XML representation [TAGML] of a Tree
Adjoining Grammar [TAG], file extension I<.tag.xml>.

The grammar may then converted in a DyALog format [file extension
I<.tag>] with B<tag_converter> (package B<tag_utils>). The grammar in
DyALog format may then be compiled into a TAG or hybrid TIG/TAG parser
with B<dyacc> (package B<DyALog>).

=head1 PACKAGES

B<installatoll.pl> install the following packages

=over 4

=item * gc6.6           : Boehm's Garbage Collector

=item * DyALog          : a parser compiler and logic programming enviromnent (ATOLL)

=item * mgcomp          : A Meta-Grammar compiler written in DyALog (ATOLL)

=item * mgtools         : An enviromnent to edit and view Meta-Grammars (ATOLL)

=item * tag_utils       : Perl modules to convert TAG grammars from TAGML
format to other formats (ATOLL)

=item * forest_utils    : Perl modules to convert parsing forests
produced by DyALog parsers. (ATOLL)

=item * lexed           : lexicon builder for fast accesses (ATOLL)

=item * lefff           : A French lexicon (ATOLL)

=item * alexina-tools   : to compile lefff (ATOLL)

=item * frmg            : A French meta-grammar (ATOLL)

=item * biomg           : Another French meta-grammar specialized for botanical descriptions (ATOLL)

=item * lefff-frmg      : Adaptation of Lefff for FRMG (ATOLL)

=item * lingpipe        : to setup pre-parsing chains (ATOLL)

=item * sxspell         : A French spelling corrector (use Lefff) (ATOLL)
 
=item * text2dag        : A French segmentor (use Lefff) (ATOLL)

=item * sxpipe          : a pre-parsing chain for French (ATOLL) including
segmentation, spelling corrections, lexicon lookup, named entities
detections, ... (use lingpipe, sxspell, text2dag)

=item * sxpipe-data (ATOLL)

=item * parserd         : to set up a small server of parsers (ATOLL)

=item * Lingua::Matcher : Natural language tagset conversion (ATOLL)

=item * syntax          : to build parsers (ATOLL)

=item * sqlite

=item * libxml2

=item * libxslt

=item * dyalog-xml      : A small API in DyALog for libxml2

=item * dyalog-sqlite   : A small API in DyALog for sqlite

=item * graphviz        : For displaying derivation and dependency forests produced by the parsers

=back

B<installatoll.pl> install the following Perl modules

=over 4

=item * AppConfig

=item * CGI

=item * DBI

=item * Data::Dumper

=item * Data::Grove

=item * ExtUtils::configPL

=item * Getopt::Mixed

=item * GraphViz

=item * IO::Socket

=item * IPC::Open2

=item * IPC::Open3

=item * IPC::Run

=item * Net::Server

=item * Parse::RecDescent

=item * Parse::Yapp

=item * Regexp::Assemble

=item * Test::Cmd

=item * XML::Generator

=item * XML::Parser

=back

=head1 AUTHORS

=over 4

=item Eric de la Clergerie, Eric.De_La_Clergerie@inria.fr

=item Isabelle Cabrera, Isabelle.Cabrera@inria.fr

=back

=head1 SEE ALSO

=over 4

=item * Inria GForge project page L<http://lingwb.gforge.inria.fr>

=item * ATOLL Home page L<http://atoll.inria.fr>

where you can access the following informations

=over 4

=item + Catalog (A catalog of ATOLL software)

=item + Demo (including a demo of the server of parsers and a grammar browser)

=item + Publications

=back

=back


=cut

