#!/usr/bin/perl -w
use strict;
use IPC::Run qw( run timeout ) ;
use File::Basename;
use AppConfig qw/:argcount :expand/;

use lib::Packg;
use lib::Packg::Perl;
use lib::Packg::Autotools;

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
			    "download=s"    => {DEFAULT => 'SVN'}, # SVN or FTP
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
my $aclocal     = $config->aclocal;
my $vardir      = $config->vardir;
my $gforge_user = $config->gforge_user;

my $perlversion = sprintf("%vd",$^V);

my $atollftp = "ftp://ftp.inria.fr/INRIA/Projects/Atoll/Eric.Clergerie/";
my $gforgesvn = "scm.gforge.inria.fr/svn";

my %LENV = (
	    PREFIX          => "$basedir/root",
	    BINDIR          => "$basedir/root/bin",
	    LIBDIR          => "$basedir/root/lib",
	    DYALOGLIBDIR    => "$basedir/root/lib/DyALog",
	    INCLUDEDIR      => "$basedir/root/include",
	    SHARE           => "$basedir/root/share",
	    MANDIR          => "$basedir/root/man",
	    ACLOCAL         => "$basedir/root/share/aclocal",
	    ETC             => "$basedir/root/etc",
	    VAR             => "$vardir/var",
	    PERL5LIB        => "$basedir/root/lib/perl5/site_perl:$basedir/root/lib/perl5/site_perl/$perlversion:$basedir/root/share/automake-1.9",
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

#initenv();

#initialize global variables in module Packg
Packg::ini($config, \%LENV);

#define objects types (defines the way they will be compiled)
my $autotools = 'Autotools';
my $perl      = 'Perl';
my $binary    = 'Binary';

# create and register atoll packages:

Packg::register( { NAME        => 'gc6.6',
		   TYPE        => $autotools,
		   NONLOCALDEP => "/usr/lib/libgc.so.1",
		   FTP         => "http://www.hpl.hp.com/personal/Hans_Boehm/gc/gc_source/gc6.6.tar.gz"
		   # CONFIGURE => ["--includedir=$LENV{INCLUDEDIR}/gc"]
		   });

Packg::register( { NAME        => 'DyALog',
		   TYPE        => $autotools,
		   # PB with release because of incompatibility with gcc
		   #FTP         => "$atollftp/DyALog/DyALog-1.11.0.tar.gz",
		   SVN         => "$gforgesvn/dyalog/DyALog/trunk",
		   CONFIGURE   => ["--includedir=/usr/lib"],
		   PROJECT     => 'dyalog',
		   DEPEND      => { 'gc6.6'  => 1,
				    #flex     => 1,
				    #byacc    => 1,
				    #texinfo  => 1
				}
		   #CPAN       => ['Test::Cmd'] ## optional
	       });

Packg::register( { NAME        => 'lexed',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/lexed-4.6.tar.gz", # PB
		   SVN         => "$gforgesvn/lingwb/lexed/trunk", # OK
		   PROJECT     => 'lingwb'
		   });

Packg::register( { NAME        => 'dyalog-xml',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/dyalog-xml-1.0.1.tar.gz",
		   SVN         => "$gforgesvn/dyalog/dyalog-xml/trunk",
		   PROJECT     => 'dyalog',
		   DEPEND      => { DyALog  => 1,
				    libxml2 => 1
				    }
	       });

Packg::register( { NAME        => 'dyalog-sqlite',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/dyalog-sqlite-1.0.0.tar.gz",
		   SVN         => "$gforgesvn/dyalog/dyalog-sqlite/trunk",
		   PROJECT     => 'dyalog',
		   DEPEND      => { DyALog   => 1,
				    'sqlite' => 1
				    }
	       });

#non local dependencies
Packg::register( { NAME        => 'sqlite',
		   NONLOCALDEP => '/usr/lib/libsqlite3.so.0',
		   TYPE        => $autotools,
		   FTP         => 'http://www.sqlite.org/sqlite-3.3.4.tar.gz',
		   CONFIGURE   => ['--disable-tcl'] 
		   });

Packg::register( { NAME        => 'libxml2',
		   NONLOCALDEP => '/usr/lib/libxml2.so.2',
		   TYPE        => $autotools,
		   FTP         => 'ftp://fr.rpmfind.net/pub/libxml/libxml2-2.6.23.tar.gz'  
		   });

Packg::register( { NAME        => 'libxslt',
		   NONLOCALDEP => '/usr/lib/libxslt.so.1',
		   TYPE        => $autotools,
		   FTP         => 'ftp://fr.rpmfind.net/pub/libxml/libxslt-1.1.9.tar.gz'
		   });
###

Packg::register( { NAME        => 'mgcomp',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/mgcomp-1.4.1.tar.gz",
		   SVN         => "$gforgesvn/mgkit/mgcomp/trunk",
		   REVISION    => 119,
		   PROJECT     => 'mgkit',
		   DEPEND      => { DyALog => 1 }
	       });

Packg::register( { NAME        => 'mgtools',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/mgtools-1.0.1.tar.gz",
		   SVN         => "$gforgesvn/mgkit/mgtools/trunk",
		   PROJECT     => 'mgkit',
		   DEPEND      => { libxml2 => 1 }
	       });

Packg::register( { NAME        => 'alexina-tools',
		   TYPE        => $autotools,
		   SVN         => "$gforgesvn/alexina/alexina-tools/trunk",
		   PROJECT     => 'alexina',
		   DEPEND      => { lexed => 1 },	
	           });

Packg::register( { NAME        => 'lefff',
		   TYPE        => $autotools,
		   SVN         => "$gforgesvn/alexina/lefff/trunk",
		   CONFIGURE   => ["--with-alexinatoolsdir=$LENV{SHARE}/alexina-tools"],
		   PROJECT     => 'alexina',
		   DEPEND      => { 'alexina-tools' => 1,
				    lexed => 1 ,
				    },
		   PREPROCESS  => sub {
		                    ## tmp: should be fixed by Benoit
		                    system('touch avoirC1pC2.lex');
		                  }
	           });

Packg::register( { NAME        => 'lefff-frmg',
		   TYPE        =>  $autotools,
		   SVN         => "$gforgesvn/alexina/lefff-frmg/trunk",
		   CONFIGURE   => ["--with-lefffdir=$LENV{SHARE}/lefff"],
		   DEPEND      => { lexed => 1,
				    lefff => 1
				    }
	           });

Packg::register( { NAME        => 'frmg',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/frmg-1.0.0.tar.gz",
		   SVN         => "$gforgesvn/mgkit/frmg/trunk",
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
		   POSTPROCESS => { 'register_parsers' => 1}
	       });

Packg::register( { NAME        => 'biomg',
		   TYPE        => $autotools,
		   SVN         => "$gforgesvn/mgkit/biomg/trunk",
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
		   POSTPROCESS => { 'register_parsers' => 1}
	       });

Packg::register( { NAME        => 'tag_utils',
		   TYPE        => $perl,
		   FTP         => "$atollftp/TAG/tag_utils-1.10.tar.gz",
		   SVN         => "$gforgesvn/mgkit/tag_utils/trunk",
		   PROJECT     => 'mgkit',
		   CPAN        => [ 'Getopt::Mixed',
				    'XML::Parser',
				    'DBI', 
				    'XML::Generator',
				    ]
		   });

Packg::register( { NAME        => 'forest_utils',
		   TYPE        => $perl,
		   FTP         => "$atollftp/TAG/forest_utils-0.07.tar.gz",
		   SVN         => "$gforgesvn/lingwb/forest_utils/trunk",
		   PROJECT     => 'lingwb',
		   CPAN        => [ 'Getopt::Mixed',
				    'XML::Parser',
				    'XML::Generator',
				    'Data::Dumper',
				    'Parse::RecDescent'
				    ]
		   });

Packg::register( { NAME        => 'parserd',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/parserd-2.1.4.tar.gz",
		   SVN         => "$gforgesvn/lingwb/parserd/trunk",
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
				   "--localstatedir=$LENV{VAR}"]
		   });


# ## Try to install packages derived from syntax !

# # doesn't compile
Packg::register( { NAME        => 'sxspell',
		   TYPE        => $autotools,
		   FTP         => "https://gforge.inria.fr/frs/download.php/1065/sxspell-1.1.0.tar.gz",
		   #FTP         => "$atollftp/TAG/sxspell-1.0.0.2006-06-16.tar.gz",
		   SVN         => "$gforgesvn/lingwb/sxspell/trunk",
		   # svn version doesn't contain postprocess files
		   PROJECT     => 'lingwb',
		   #update     => 1,
		   DEPEND      => { lefff        => 1},
		   POSTPROCESS => { bininstall      => ["ieme.out", "named_entity.out", "sxspeller.out"],
				    pkgshareinstall => ["sxspell", "pctabr"]
				    }
	       });

Packg::register( { NAME        => 'text2dag',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/text2dag-1.0.0.2006-06-16.tar.gz",
		   SVN         => "$gforgesvn/lingwb/text2dag/trunk",
		   PROJECT     => 'lingwb',
		   #update => 1,
		   DEPEND      => { lefff        => 1},
		   POSTPROCESS => { bininstall   => ["text2dag.out", "unfold_dag.out"] }
	       });

Packg::register( { NAME        => 'lingpipe',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/lingpipe-0.2.tar.gz",
		   SVN         => "$gforgesvn/lingwb/lingpipe/trunk",
		   PROJECT     => 'lingwb'
		   });

Packg::register( { NAME        => 'sxpipe-data',
		   TYPE        => $autotools,
		   FTP         => "$atollftp/TAG/sxpipe-data-1.0.1.tar.gz",
		   #update     => 1
	       });

Packg::register( { NAME        => 'sxpipe',
		   TYPE        => $autotools,
		   FTP         => "ftp://ftp.inria.fr/INRIA/Projects/Atoll/Benoit.Sagot/sxpipe-1.0.0.tar.gz",
		   SVN         => "$gforgesvn/lingwb/sxpipe/trunk",
		   PROJECT     => 'lingwb',
		   DEPEND      => { sxspell       => 1,
				    text2dag      => 1,
				    lingpipe      => 1,
				    'sxpipe-data' => 1 
				    },
		   PREPROCESS  => sub {
			       ## tmp: should be fixed by Benoit
			       system('touch sxpipe-pol.conf.in');
			   }
	       });

Packg::register( { NAME        => 'Lingua-Matcher',
		   TYPE        => $perl,
		   # TODO release ftp
		   SVN         => "$gforgesvn/lingwb/Lingua-Matcher/trunk",
		   PROJECT     => 'lingwb',
		   CPAN        => ['Regexp::Assemble']
		   });


open(LOG,">$basedir/install.log") || die "can't open log: $!";
my $date = `date`;
chomp $date;
verbose(<<EOF);
Running $0 @SAVEDARGS
$date
----------------------------------
EOF
if ($config->run) {
    update();
    emit_setenv_script();
}
close(LOG);

# print information for the user
sub verbose {
  return unless $config->verbose;
  print STDERR @_, "\n";
  print LOG @_,"\n";
}

sub initenv {
  $ENV{LC_ALL}          = "fr_FR";
  $ENV{LD_RUN_PATH}     = "$LENV{LIBDIR}:$LENV{DYALOGLIBDIR}";
  $ENV{LD_LIBRARY_PATH} = "$LENV{LIBDIR}:$LENV{DYALOGLIBDIR}";
  $ENV{LDFLAGS}         = "-L$LENV{LIBDIR}";
  #$ENV{PERL5LIB}        = "$LENV{PERL5LIB}:$ENV{PERL5LIB}";
  $ENV{PERL5LIB}        = "$LENV{PERL5LIB}";
  $ENV{PATH}            = "$LENV{sx}/bin:$LENV{BINDIR}:$ENV{PATH}";
  $ENV{CPPFLAGS}        = "-I$LENV{INCLUDEDIR}";
  $ENV{PKG_CONFIG_PATH} = "$LENV{PKG_CONFIG_PATH}";
  $ENV{sx}              = $LENV{sx};
  $ENV{sxV}             = $LENV{sxV};
  $ENV{ACLOCAL}         = "aclocal -I $LENV{ACLOCAL}"; # because option -I is not passed through autoreconf

  use lib "$ENV{HOME}/exportbuild/root/lib/perl5/site_perl"; # pb with $basedir
}

sub update_cpan_modules {
    # get list of CPAN modules
    my @modules;
    foreach my $package (values(%Packg::package_list)) {
	foreach my $mod_name (@{$package->{CPAN}}) {
	    push (@modules, CPAN::Shell->expand("Module",$mod_name));
	}
    }

    if (@modules >= 1) {
	# configure CPAN to install packages locally

	CPAN::Shell->o("conf", ("make_arg", 
				"-I$basedir/root | tee -a $basedir/cpan.log") );
	CPAN::Shell->o("conf", ("make_install_arg", 
				"-I$basedir/root | tee -a $basedir/cpan.log") );
	CPAN::Shell->o("conf", ("makepl_arg", 
				"install_base=$basedir/root LIB=$basedir/root/lib INSTALLSITELIB=$basedir/root/lib/perl5/site_perl/$perlversion INSTALLMAN1DIR=$basedir/root/man/man1 INSTALLMAN3DIR=$basedir/root/man/man3 | tee -a $basedir/cpan.log"));
	# don't ask if there are module prerequisites
	CPAN::Shell->o("conf", ("prerequisites_policy", "follow")); 
	CPAN::Shell->install(@modules);
    }
}

############################
# install or update packages
############################
sub update {

    #update_cpan_modules(); # cpan dependencies

    # install packages specified in config file / passed as args
    # or install all packages if no args
    my @packages = @{$config->package};

    @packages = keys(%Packg::package_list) unless (@packages);
    foreach my $package (@packages) {
	$Packg::package_list{$package}->update();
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
export LC_ALL=fr_FR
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
export LC_ALL=fr_FR
export LD_RUN_PATH="$libpath:\$LD_RUN_PATH"
export LD_LIBRARY_PATH="$libpath:\$LD_LIBRARY_PATH"
export PATH="\$ATOLL_PREFIX/bin/:\$PATH"
export PERL5LIB="\${ATOLL_PREFIX}/lib/perl5/site_perl/:\${ATOLL_PREFIX}/lib/perl5/site_perl/$version:\$PERL5LIB"

exec \$ATOLL_PREFIX/sbin/parserd_service \$*
EOF
  close(SCRIPT);
  chmod 0755, $script;
  verbose("**** Please run $script to start/stop parserd server");

  ## doupdate.pl script
  $script = "$basedir/doupdate";
  open(SCRIPT,">$script") || die "can't open $script: $!";
  print SCRIPT <<EOF;
## To run again installatoll.pl with correct arguments

host=`hostname`;

## fetch new version of installatoll.pl
#if [ "\$host" != "bearn.inria.fr" ]; then
#  ssh clerger\@bearn.inria.fr:exportbuild/installatoll.pl
#fi

exec $basedir/installatoll.pl @SAVEDARGS \$@
EOF
  close(SCRIPT);
  chmod 0755, $script;
  verbose("**** Please run $script to update this local installation");

}

## Following not yet working and too long !

# 		syntax => {
# 			   ftp => "ftp://ftp.inria.fr/INRIA/Projects/Atoll/Eric.Clergerie/TAG/syntax.tar.gz",
# 			   make => \&make_syntax,
# 			   install => sub { } # no install
# 			  },

# 		sxspell => {
# 			    ftp => "ftp://ftp.inria.fr/INRIA/Projects/Atoll/Eric.Clergerie/TAG/sxspell.tar.gz",
# 			    automake => 1,
# 			    configure => ["--with-lefffdir=$LENV{SHARE}/lefff",
# 					  "--with-syntaxdir=$LENV{sx}",
# 					  "--with-syntaxver=$LENV{sxV}"
# 					 ],
# 			    depend => { 'syntax' => 1,
# 					'lefff' => 1
# 				      }
# 			   },
		
# 		text2dag => {
# 			     ftp => "ftp://ftp.inria.fr/INRIA/Projects/Atoll/Eric.Clergerie/TAG/text2dag.tar.gz",
# 			     automake => 1,
# 			     configure => ["--with-lefffdir=$LENV{SHARE}/lefff",
# 					   "--with-syntaxdir=$LENV{sx}",
# 					   "--with-syntaxver=$LENV{sxV}"
# 					  ],
# 			     depend => { 'syntax' => 1,
# 					 'lefff' => 1
# 				       }
# 			    },

# 		graphviz => {
# 			     ftp => "http://www.graphviz.org/pub/graphviz/ARCHIVE/graphviz-2.8.tar.gz",
# 			     optional => 1
# 			    }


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

=item --user=<user>               [default clerger]

=item --group=<group>             [default atoll]

=item --gforge_user=<gforge_user> (to download sources from the svn repository on Gforge)

=item --download=<download>       [default SVN]

=item --linux32                   (to force 32bit emulation mode on 64bit machines)

=back

=head1 DESCRIPTION

B<installatoll.pl> is a tentative Perl script to help users to install locally
the ATOLL French linguistic processing chain based on DyALog, FRMG,
lefff, lefff-frmg, sxpipe. A server of parser is also installed.

There is no need to be root to install the whole chain. Everything is
installed under the path specified with option B<--basedir>
[default=${HOME}/exportbuild].

B<installatoll.pl> tries to get the latest versions of some packages by using
the subversion repository on Gforge. In order to work correctly, you need to change the
value of option B<--gforge_user>. 

After running B<installatoll.pl>, it is strongly recommended to look at log
file <basedir>/install.log to search for errors, because B<installatoll.pl>
doesn't not explicitly mention them ! (Yes, this script should really
be improved). In case of errors, look at the section B<DEPENDENCIES>
to check if some package is missing.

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

=item * frmg: A French meta-grammar (ATOLL)

=item * biomg: Another French meta-grammar specialized for botanical descriptions (ATOLL)

=item * lefff-frmg: Adaptation of Lefff for FRMG (ATOLL)

=item * lingpipe: to setup pre-parsing chains (ATOLL)

=item * sxspell: A French spelling corrector (use Lefff)
 
=item * text2dag: A French segmentor (use Lefff)

=item * sxpipe: a pre-parsing chain for French (ATOLL) including
segmentation, spelling corrections, lexicon lookup, named entities
detections, ... (use lingpipe, sxspell, text2dag)

=item * parserd: to set up a small server of parsers (ATOLL)

=item * sqlite

=item * libxml2

=item * libxslt

=item * dyalog-xml: A small API in DyALog for libxml2

=item * dyalog-sqlite: A small API in DyALog for sqlite

=back

=head1 DEPENDENCIES

B<installatoll.pl> installs several packages, fetching them either through svn
or by ftp. They are then compiled, which requires the use of a recent
development toolkit including: automake (= 1.9) ; autoconf (> 2.59) ;
libtool (> 1.5) ; pkg-config (> 0.15.0). This development toolkit is not
installed by B<installatoll.pl>.

There are several other packages that are not (yet) installed by
B<installatoll.pl>, essentially Perl modules.

=over 4

=item   * recode

=item   * Parse::RecDescent

=item   * Parse::Yapp

=item   * List::Compare

=item   * XML::Twig

=item   * XML::Generator

=item   * IO::Tty

=item   * Lingua::Features

=item   * Data::Compare

=item   * List::Compare

=item   * Clone

=item   * Regexp::Assemble

To be able to run sxpipe-biotim from biolexer.pl (package biomg)

=item   * AppConfig

=item   * Getopt::Mixed

This one should be removed in favor of AppConfig, someday !

=item   * Net::Server

To be able to run the server of parsers

=item   * CGI

=item   * XML::Parser

=item   * DBI

Not useful, but needed for historical reasons !

=item   * Data::Grove

=item   * IPC::Run

=item   * (optional) graphviz 

For displaying derivation and dependency forests produced by the parsers 

=item   * (optional) dillo

For displaying HTML streams produced by B<testparser> 


=item   * (optional) uDraw or daVinci

For viewing Meta-Grammars hierarchies (with mgviewer in package mgtools)

=back

=head1 AUTHORS

Eric de la Clergerie, Eric.De_La_Clergerie@inria.fr

Isabelle Cabrera, Isabelle.Cabrera@inria.fr

=head1 SEE ALSO

=over 4

=item * ATOLL Home page L<http://atoll.inria.fr>

where you can access the following informations

=over 4

=item + Catalog (A catalog of ATOLL software)

=item + Demo (including a demo of the server of parsers and a grammar browser)

=item + Publications

=back

=back


=cut

