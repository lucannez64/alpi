#!/usr/bin/perl -w
use strict;
use IPC::Run qw( run timeout ) ;
use File::Basename;
use AppConfig qw/:argcount :expand/;
#use ExtUtils::Install;

use lib::Packg;
use lib::Packg::Perl;
use lib::Packg::Autotools;
use lib::Packg::Syntax;
use lib::Packg::Binary;

use CPAN;

# read configuration file / parse command line arguments
my $config = AppConfig->new(
                            "verbose!"      => {DEFAULT => 1},
			    "basedir=f"     => {DEFAULT => "$ENV{HOME}/exportbuild"},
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
			    "force!"        => {DEFAULT => 0}, # force install
			    "dependencies!" => {DEFAULT => 0}, # list missing dependencies
			    "version!"      => {DEFAULT => 0}, 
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

$config->args();

my $basedir     = $config->basedir;
my $vardir      = $config->vardir;
my $perlversion = sprintf("%vd",$^V);
my $atollftp    = "ftp://ftp.inria.fr/INRIA/Projects/Atoll/Eric.Clergerie";
my $atollsvn    = "scm.gforge.inria.fr/svn";

my %LENV = (
	    PREFIX          => "$basedir/root",
	    BINDIR          => "$basedir/root/bin",
	    LIBDIR          => "$basedir/root/lib",
	    DYALOGLIBDIR    => "$basedir/root/lib/DyALog",
	    INCLUDEDIR      => "$basedir/root/include",
	    SHAREDIR        => "$basedir/root/share",
	    MANDIR          => "$basedir/root/man",
	    ACLOCAL         => "$basedir/root/share/aclocal",
	    ETC             => "$basedir/root/etc",
	    VAR             => "$vardir/var",
	    PERL5LIB        => "$basedir/root/lib/perl5/site_perl:$basedir/root/lib/perl5/site_perl/$perlversion:$basedir/root/share/automake-1.9",
	    PERLDIR         => "$basedir/root/lib/perl5/site_perl",
	    PERLDIRV        => "$basedir/root/lib/perl5/site_perl/$perlversion",
	    CGIDIR          => "$basedir/root/var/www/cgi-bin",
	    MODPERLDIR      => "$basedir/root/var/www/perl",
	    INITDIR         => "$basedir/root/etc/init.d",
	    PKG_CONFIG_PATH => "$basedir/root/lib/pkgconfig",
	    sx              => "$basedir/src/syntax/linux-i386",
	    sxV             => "6.0",
	    sxSRC           => "$basedir/src/syntax/"
	   );

initenv();

print STDERR "basedir=$basedir\n";
mkdir "$basedir";
mkdir "$vardir";
chdir "$vardir";
foreach my $dir (qw{var var/log var/run}) {
  mkdir $dir;
 }
chdir "$basedir";
foreach my $dir (qw{src root root/share root/share/aclocal 
		    root/lib root/bin root/etc root/etc/init.d}) {
  mkdir $dir;
}

#initialize global variables in module Packg
Packg::ini($config, \%LENV);

#define objects types (defines the way they will be compiled)
my $autotools = 'Autotools';
my $perl      = 'Perl';
my $binary    = 'Binary';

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


# project ATOLL linguistic workbench
#################################################################

Packg::register( { NAME        => 'lexed',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/lexed-4.7.tar.gz",
		   SVN         => "$atollsvn/lingwb/lexed/trunk",
		   PROJECT     => 'lingwb',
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
		   PROJECT     => 'lingwb',
		   DEPEND      => { sxspell       => 1,
				    text2dag      => 1,
				    lingpipe      => 1,
				    'sxpipe-data' => 1,
				},
		   CONFIGURE   => ["--with-lefffdir=$LENV{SHAREDIR}/lefff"],
		   PREPROCESS  => sub {
			       ## tmp: should be fixed by Benoit
			       system('touch sxpipe-pol.conf.in');
			   },
		   INSTALLED   => ["bin/sxpipe", "share/sxpipe"],
		   VERSION     => ["1.0.0", "pkg-config", "--modversion sxpipe"],
	       });

Packg::register( { NAME        => 'sxpipe-data',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/sxpipe-data-1.0.1.tar.gz",
		   SVN         => "$atollsvn/lingwb/sxpipe-data/trunk",
		   INSTALLED   => ["share/sxpipe-data/bibliographic_references.txt",
				   "share/sxpipe-data/biotimabr",
				   "share/sxpipe-data/scientific_names.txt"],
	       });

Packg::register( { NAME        => 'Lingua-Matcher',
		   TYPE        => $perl,
		   #FTP TODO : release
		   SVN         => "$atollsvn/lingwb/Lingua-Matcher/trunk",
		   PROJECT     => 'lingwb',
		   CPAN        => ['Regexp::Assemble'],
		   INSTALLED   => ["lib/perl5/site_perl/$perlversion/Lingua/Matcher.pm"],
		   #VERSION     => ["0.1", "Lingua::Matcher"],
	       });

Packg::register( { NAME        => 'forest_utils',
		   TYPE        => $perl,
		   FTP         => "$atollftp/TAG/forest_utils-0.08.tar.gz",
		   SVN         => "$atollsvn/lingwb/forest_utils/trunk",
		   PROJECT     => 'lingwb',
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
		   PROJECT     => 'lingwb',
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
		   PROJECT     => 'lingwb',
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
		   PROJECT     => 'lingwb',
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
		   PROJECT     => 'lingwb',
		   INSTALLED   => ["bin/lingpipe",
				   "bin/lingpiped",
				   "share/lingpipe/lingpipe.xsl",
				   ],
		   VERSION     => ["0.2", "pkg-config", "--modversion lingpipe"],
		   });


# project metagrammar toolkit
#################################################################

Packg::register( { NAME        => 'mgcomp',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/mgcomp-1.4.1.tar.gz",
		   SVN         => "$atollsvn/mgkit/mgcomp/trunk",
		   PROJECT     => 'mgkit',
		   DEPEND      => { DyALog => 1 },
		   INSTALLED   => ["bin/mgcomp"],
		   VERSION     => ["1.4.1", "pkg-config", "--modversion mgcomp"],
	       });

Packg::register( { NAME        => 'mgtools',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/mgtools-2.0.0.tar.gz",
		   SVN         => "$atollsvn/mgkit/mgtools/trunk",
		   PROJECT     => 'mgkit',
		   DEPEND      => { libxml2 => 1 },
		   INSTALLED   => ["share/aclocal/mgtools.m4"],
		   VERSION     => ["2.0.0", "mgtools-config", "--version"],
	       });

Packg::register( { NAME        => 'frmg',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/frmg-1.0.2.tar.gz",
		   SVN         => "$atollsvn/mgkit/frmg/trunk",
		   PROJECT     => 'mgkit',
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
		   PROJECT     => 'mgkit',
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
		   PROJECT     => 'mgkit',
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
		   PROJECT     => 'alexina',
		   DEPEND      => { lexed => 1 },
		   INSTALLED   => ["share/alexina-tools",
				   "share/aclocal/alexina.m4"],
	           });

Packg::register( { NAME        => 'lefff',
		   TYPE        => $autotools,
		   #FTP TODO : release
		   SVN         => "$atollsvn/alexina/lefff/trunk",
		   CONFIGURE   => ["--with-alexinatoolsdir=$LENV{SHAREDIR}/alexina-tools"],
		   PROJECT     => 'alexina',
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



open(LOG,">$basedir/install.log") || die "can't open log: $!";
my $date = `date`;
chomp $date;
verbose(<<EOF);
Running $0 @SAVEDARGS
$date
----------------------------------
EOF


# print information for the user
sub verbose {
  return unless $config->verbose;
  print STDERR @_, "\n";
  print LOG @_,"\n";
}

# print required non local dependencies
sub check_nonlocaldep {

    foreach my $package (@_) {
	my $pkg = $Packg::package_list{$package};
	next if ($pkg->{DEPCHECK});
	next if ($pkg->{ATOLLDEP} && !$config->gforge_user);
	check_nonlocaldep($pkg->{DEPEND}) if $pkg->{DEPEND};

	if ($pkg->{NONLOCALDEP} && !$pkg->uptodate()) {
	    my $dep = $pkg->{NAME};
	    $dep .= ' '.${$pkg->{VERSION}}[0] if $pkg->{VERSION};
	    print $dep, "\n";
	}
	$pkg->{DEPCHECK} = 1;
    }

}

# list dependencies
if ($config->dependencies) {

    my @packages = @{$config->package};
    @packages = sort keys(%Packg::package_list) unless (@packages);
    
    # print cpan dependencies
    print join("\n", cpan_dependencies(@packages)), "\n\n";
    
    # print non local dependencies
    check_nonlocaldep(@packages);

    exit;
}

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
}

# run install
if ($config->run) {
    check_atoll_dep() if ($config->gforge_user);
    verbose "\n----------------------------------\n";
    update();
    emit_setenv_script();
}
close(LOG);


sub initenv {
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

  use lib "$LENV{PERLDIR}"; # pb with $basedir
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

sub update_cpan_modules {
    my @packages = @_;
    my @modules;

    foreach my $mod_name (cpan_dependencies(@packages)) {
	push (@modules, CPAN::Shell->expand("Module",$mod_name));
    }


    if (@modules >= 1) {
	# configure CPAN to install packages locally

	CPAN::Shell->o("conf", ("make_arg", 
				"-I$basedir/root | tee -a $basedir/cpan.log") );
	CPAN::Shell->o("conf", ("make_install_arg", 
				"-I$basedir/root/lib/perl5/site_perl/$perlversion | tee -a $basedir/cpan.log") );
# 	CPAN::Shell->o("conf", ("makepl_arg", 
# 				#install_base=$basedir/root
# 				"LIB=$basedir/root/lib INSTALLSITELIB=$basedir/root/lib/perl5/site_perl/$perlversion INSTALLBIN=$basedir/root/bin INSTALLSITEBIN=$basedir/root/bin INSTALLMAN1DIR=$basedir/root/man/man1 INSTALLSITEMAN1DIR=$basedir/root/man/man1 INSTALLMAN3DIR=$basedir/root/man/man3 INSTALLSITEMAN3DIR=$basedir/root/man/man3 INSTALLPRIVLIB=$basedir/root/lib/perl5/site_perl/$perlversion INSTALLSCRIPT=$basedir/root/bin INSTALLBIN=$basedir/root/bin | tee -a $basedir/cpan.log" ));

	  CPAN::Shell->o("conf", ("makepl_arg", 
				  #"install_base=$basedir/root LIB=$basedir/root/lib INSTALLSITELIB=$basedir/root/lib/perl5/site_perl/$perlversion INSTALLMAN1DIR=$basedir/root/man/man1 INSTALLMAN3DIR=$basedir/root/man/man3 | tee -a $basedir/cpan.log"));
				  "install_base=$basedir/root/ 
LIB=$basedir/root/lib/ 
INSTALLSITELIB=$basedir/root/lib/perl5/site_perl/$perlversion 
INSTALLMAN1DIR=$basedir/root/man/man1 
INSTALLMAN3DIR=$basedir/root/man/man3 
INSTALLSITEMAN1DIR=$basedir/root/man/man1 
INSTALLSITEMAN3DIR=$basedir/root/man/man3 
INSTALLPRIVLIB=$basedir/root/lib/perl5/site_perl/$perlversion 
INSTALLSITEBIN=$basedir/root/bin 
INSTALLSCRIPT=$basedir/root/bin 
INSTALLBIN=$basedir/root/bin | tee -a $basedir/cpan.log"));
	  

	# don't ask if there are module prerequisites
	CPAN::Shell->o("conf", ("prerequisites_policy", "follow")); 
	CPAN::Shell->install(@modules);
    }
    print "\n----------------------------------\n\n";
}

##############################
# install or update packages #
##############################
sub update {

    # install packages specified in config file / passed as args
    # or install all packages if no args
    my @packages = @{$config->package};
    @packages = sort keys(%Packg::package_list) unless (@packages);

    update_cpan_modules(@packages); # cpan dependencies

    foreach my $package (@packages) {
	if(!exists $Packg::package_list{$package}) {
	    verbose "Package $package does not exist.";
	    die;
	}
	else {
	    $Packg::package_list{$package}->update()
		if ($Packg::package_list{$package}->{TYPE});
	}
    }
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
  my $script = "$basedir/root/setenv.sh";
  open(SCRIPT,">$script") || die "can't open $script: $!";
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
export PERL5LIB="\${ATOLL_PREFIX}/lib/perl5/site_perl/:\${ATOLL_PREFIX}/lib/perl5/site_perl/$version:\${ATOLL_PREFIX}/share/automake-1.9/:\$PERL5LIB"
export PKG_CONFIG_PATH="\${ATOLL_PREFIX}/lib/pkgconfig:\$PKG_CONFIG_PATH"

EOF
  close(SCRIPT);
  chmod 0755, $script;
  verbose("**** Please source $script before using packages");

  ## parserd_service script
  $script = "$basedir/root/parserd_service";
  open(SCRIPT,">$script") || die "can't open $script: $!";
  print SCRIPT <<EOF;
## Source this file or add it to your .bash_profile

## Edit following variable
export ATOLL_PREFIX="$LENV{PREFIX}"

## Following variables should be ok
#export LC_ALL=fr_FR
export LD_RUN_PATH="$libpath:\$LD_RUN_PATH"
export LD_LIBRARY_PATH="$libpath:\$LD_LIBRARY_PATH"
export PATH="\$ATOLL_PREFIX/bin/:\$PATH"
export PERL5LIB="\${ATOLL_PREFIX}/lib/perl5/site_perl/:\${ATOLL_PREFIX}/lib/perl5/site_perl/$version:\$PERL5LIB"

exec \$ATOLL_PREFIX/sbin/parserd_service \$*
EOF
  close(SCRIPT);
  chmod 0755, $script;
  verbose("**** Please run $script to start/stop parserd server");

#   ## doupdate.pl script
#   $script = "$basedir/doupdate";
#   open(SCRIPT,">$script") || die "can't open $script: $!";
#   print SCRIPT <<EOF;
# ## To run again installatoll.pl with correct arguments

# host=`hostname`;

# ## fetch new version of installatoll.pl
# if [ "\$host" != "bearn.inria.fr" ]; then
#   ssh clerger\@bearn.inria.fr:exportbuild/installatoll.pl
# fi

# exec $basedir/installatoll.pl @SAVEDARGS \$@
# EOF
#   close(SCRIPT);
#   chmod 0755, $script;
#   verbose("**** Please run $script to update this local installation");

}

=head1 NAME

installatoll.pl -- local install of ATOLL French linguistic processing chain

=head1 SYNOPSIS

    ./installatoll.pl [options]

where the options are

=over 4

=item --config=F<file>            (to read a specific config file [default F<install.conf>])

=item --basedir=F<path>           [default F<${HOME}/exportbuild>]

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

=back

=head1 DESCRIPTION

B<installatoll.pl> is a tentative Perl script to help users to install
locally the ATOLL French linguistic processing chain based on DyALog,
FRMG, lefff, lefff-frmg, sxpipe. A server of parser is also installed.

The latest version of this script can be retrieved from the Atoll
Subversion repository typing:

svn checkout svn://scm.gforge.inria.fr/svn/lingwb/installatoll/trunk installatoll

There is no need to be root to install the whole chain. Everything is
installed under the path specified with option B<--basedir>
[default=${HOME}/exportbuild].

You can run B<installatoll.pl> either downloading the latest stable
release from FTP, or retrieving the latest version from the subversion
repository on Inria Gforge.

The stable version is retrieved by default.

If you choose to get the latest version from the Subversion
repository, you need to change the value of option B<--gforge_user> to
your GForge login. If you do not have a GForge account, you can create
one filling the following form:
L<https://gforge.inria.fr/account/register.php>. Then you should
contact the author of this script to get access to the sources (some
are public, other private).

To force installation specify option B<--force>, otherwise the script
will not install a package if it is up to date.

After running B<installatoll.pl>, type the following commands under
the directory <basedir>/root/:

=over 4

=item source setenv.sh

=item ./parserd_service start

=back

It is strongly recommended to look at log file <basedir>/install.log
to search for errors, because B<installatoll.pl>
does not explicitly mention them ! (Yes, this script should really
be improved). In case of errors, look at the section B<DEPENDENCIES>
to check if some package is missing.

Examples:

=over 4

=item ./installatoll.pl

to install the whole chain from the releases

=item ./installatoll.pl --gforge_user=mygforgelogin

to install the whole chain from the Subversion repository

=item ./installatoll.pl --gforge_user=mygforgelogin --package=frmg

to install frmg

=back

=head2 USING THE FRENCH PROCESSING CHAIN

The server of parser may be started and stopped by the following commands
     <basedir>/root/parserd_service start
     <basedir>/root/parserd_service stop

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
      source <basedir>/root/setenv.sh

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

=head2 A LINGUISTIC TOOLKIT TO DESIGN GRAMMARS

B<installatoll.pl> installs a linguistic development toolkit to build and
compile your own grammars. The best starting point is to look at the
package B<frmg> (under <basedir>/src/).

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

=item * gc6.6 : Boehm's Garbage Collector

=item * DyALog : a parser compiler and logic programming enviromnent (ATOLL)

=item * mgcomp : A Meta-Grammar compiler written in DyALog (ATOLL)

=item * mgtools : An enviromnent to edit and view Meta-Grammars (ATOLL)

=item * tag_utils : Perl modules to convert TAG grammars from TAGML
format to other formats (ATOLL)

=item * forest_utils : Perl modules to convert parsing forests
produced by DyALog parsers. (ATOLL)

=item * lexed: lexion builder for fast accesses (ATOLL)

=item * lefff: A French lexicon (ATOLL)

=item * alexina-tools: to compile lefff (ATOLL)

=item * frmg: A French meta-grammar (ATOLL)

=item * biomg: Another French meta-grammar specialized for botanical descriptions (ATOLL)

=item * lefff-frmg: Adaptation of Lefff for FRMG (ATOLL)

=item * lingpipe: to setup pre-parsing chains (ATOLL)

=item * sxspell: A French spelling corrector (use Lefff)
 
=item * text2dag: A French segmentor (use Lefff)

=item * sxpipe: a pre-parsing chain for French (ATOLL) including
segmentation, spelling corrections, lexicon lookup, named entities
detections, ... (use lingpipe, sxspell, text2dag)

=item * sxpipe-data (ATOLL)

=item * parserd: to set up a small server of parsers (ATOLL)

=item * Lingua::Matcher: Natural language tagset conversion (ATOLL)

=item * syntax: to build parsers (ATOLL)

=item * sqlite

=item * libxml2

=item * libxslt

=item * dyalog-xml: A small API in DyALog for libxml2

=item * dyalog-sqlite: A small API in DyALog for sqlite

=item * graphviz: For displaying derivation and dependency forests produced by the parsers

=back

=head1 DEPENDENCIES

B<installatoll.pl> installs several packages, fetching them either through svn
or by ftp. They are then compiled, which requires the use of a recent
development toolkit including: 

=over 4

=item * automake (= 1.9)

=item * autoconf (> 2.59)

=item * libtool (> 1.5) 

=item * pkg-config (> 0.15.0)

=back

This development toolkit is not
installed by B<installatoll.pl>.

The Perl modules AppConfig, File and IPC::Run are necessary to run B<installatoll.pl>.

You also need to have B<CPAN> (Comprehensive Perl Archive Network)
installed for the script to install Perl modules. You can check by
typing "cpan" in command prompt. If you run cpan for the first time,
type "perl -MCPAN -e shell" and you will have to answer some questions
to set your preferences in a configuration script. Then you need to
save your configuration typing "o conf commit", otherwise, any time
you run installatoll.pl, you will be prompted to edit the
configuration file.

There are several other packages that are not installed by
B<installatoll.pl>.

=over 4

=item   * recode

=item   * (optional) dillo

For displaying HTML streams produced by B<testparser> 


=item   * (optional) uDraw or daVinci

For viewing Meta-Grammars hierarchies (with mgviewer in package mgtools)

=item   * perlcc (for lefff)

=back

=head1 AUTHORS

Eric de la Clergerie, Eric.De_La_Clergerie@inria.fr

Isabelle Cabrera, Isabelle.Cabrera@inria.fr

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

