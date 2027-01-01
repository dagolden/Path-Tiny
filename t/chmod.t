use 5.008001;
use strict;
use warnings;
use Test::More 0.96;

use lib 't/lib';
use TestUtils qw/exception/;

use Path::Tiny;

my $fh = path("t/data/chmod.txt")->openr;

while ( my $line = <$fh> ) {
    chomp $line;
    my ( $chmod, $orig, $expect ) = split " ", $line;
    my $got = sprintf( "%05o", Path::Tiny::_symbolic_chmod( oct($orig), $chmod ) );
    is( $got, $expect, "$orig -> $chmod -> $got" );
}

my $path = Path::Tiny->tempfile;

like(
    exception { $path->chmod("ldkakdfa") },
    qr/Invalid mode argument/,
    "Invalid mode throws exception"
);

like(
    exception { $path->chmod("sdfa=kdajfkl") },
    qr/Invalid mode clause/,
    "Invalid mode clause throws exception"
);

ok( exception { path("adljfasldfj")->chmod(0700) },
    "Nonexistent file throws exception" );

my $mode_file      = Path::Tiny->tempfile;
my $supports_modes = $^O ne 'MSWin32' && $^O ne 'msys' && $^O ne 'cygwin';

SKIP: {
    skip "No full chmod support on $^O", 1 unless $supports_modes;

    for my $case (
        [ 0640,     0640 ],
        [ "0640",   0640 ],
        [ "0640\n", 0640 ],
        [ "416",    0640 ],
        [ 0100640,  0640 ], # stat->mode includes the file type
        [ "0",      0000 ],
        [ "u=rw",   0600 ],
        [ "u+x",    0700 ],
      )
    {
        my ( $arg, $expect ) = @$case;
        ( my $label = $arg ) =~ s/\n/\\n/;
        chmod 0600, "$mode_file";
        ok( $mode_file->chmod($arg), "chmod('$label') succeeds" );
        is( $mode_file->stat->mode & 07777, $expect, "chmod('$label') sets mode" );
    }
}

for my $arg ( "ref1.txt", "u+w1", "0999", "7x5", "0755x", "0x1ff", "-1", "1.5", "" )
{
    chmod 0600, "$mode_file";
    my $before = $mode_file->stat->mode;
    like(
        exception { $mode_file->chmod($arg) },
        qr/Invalid mode (?:argument|clause)/,
        "chmod('$arg') throws exception"
    );
    is( $mode_file->stat->mode, $before, "chmod('$arg') leaves mode unchanged" );
}

done_testing;
# COPYRIGHT

# vim: ts=4 sts=4 sw=4 et:
