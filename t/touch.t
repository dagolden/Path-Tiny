use 5.008001;
use strict;
use warnings;
use Test::More 0.96;

use lib 't/lib';
use TestUtils qw/exception/;

use Path::Tiny;

my $dir = Path::Tiny->tempdir;

{
    my $file = $dir->child("new.txt");
    is( $file->touch, $file, "touch returns the path" );
    ok( $file->exists, "touch creates missing file" );

    my $epoch = time - 10;
    utime $epoch, $epoch, "$file";
    $file->touch;
    ok( $file->stat->mtime > $epoch, "touch sets mtime to current time" );
}

{
    my $file = $dir->child( "subdir", "touched.txt" );
    $file->touchpath->spew("Hello World\n");
    is( $file->slurp, "Hello World\n", "touchpath can chain" );
}

for my $epoch ( 0, 1_000_000_000, "1000000000", "1000000000\n", 1_000_000_000.5,
    "1e9" )
{
    ( my $label = $epoch ) =~ s/\n/\\n/;
    my $file = $dir->child("valid.txt");
    is( exception { $file->touch($epoch) }, '',   "touch('$label') succeeds" );
    is( int $file->stat->mtime, int( 0+ $epoch ), "touch('$label') sets mtime" );
}

SKIP: {
    my $file = $dir->child("negative.txt")->touch;
    skip "Negative times not supported here", 1
      unless utime( -10, -10, "$file" ) && $file->stat->mtime == -10;
    $file->touch(-20);
    is( $file->stat->mtime, -20, "touch accepts negative times" );
}

for my $epoch ( "ref.txt", "12abc", "", "1.2.3", "0x10", "inf", "nan", {},
    path("ref.txt") )
{
    my $file = $dir->child("existing.txt")->touch(1_000_000_000);
    like(
        exception { $file->touch($epoch) },
        qr/Invalid time argument/,
        "touch('$epoch') throws exception"
    );
    is( $file->stat->mtime, 1_000_000_000, "touch('$epoch') leaves mtime unchanged" );

    my $missing = $dir->child("missing.txt");
    like(
        exception { $missing->touch($epoch) },
        qr/Invalid time argument/,
        "touch('$epoch') on missing file throws exception"
    );
    ok( !$missing->exists, "touch('$epoch') doesn't create missing file" );
    $missing->remove;
}

done_testing;
# COPYRIGHT

# vim: ts=4 sts=4 sw=4 et:
