use 5.008001;
use strict;
use warnings;
use Test::More 0.96;

use lib 't/lib';
use TestUtils qw/exception/;

use Path::Tiny;

my @cases = (
    # path => new extension => expected path

    "replace extension" => [
        [ 'foo.txt',                      'md',     'foo.md' ],
        [ 'foo.txt',                      '.md',    'foo.md' ],
        [ 'foo.txt',                      'tar.gz', 'foo.tar.gz' ],
        [ 'foo.txt',                      '0',      'foo.0' ],
        [ './foo.txt',                    'md',     'foo.md' ],
        [ '../foo.txt',                   'md',     '../foo.md' ],
        [ 'a/foo.txt',                    'md',     'a/foo.md' ],
        [ '/a/foo.txt',                   'md',     '/a/foo.md' ],
        [ 'a.d/',                         'md',     'a.md' ],
        [ 'foo.tar.gz',                   'bz2',    'foo.tar.bz2' ],
        [ 'foo..txt',                     'md',     'foo..md' ],
        [ 'foo.',                         'md',     'foo.md' ],
        [ 'C:/temp/myfile.com.extension', 'old',    'C:/temp/myfile.com.old' ],
    ],

    "add extension" => [
        [ 'foo',                     'md',  'foo.md' ],
        [ 'foo',                     '.md', 'foo.md' ],
        [ 'foo/',                    'md',  'foo.md' ],
        [ '/foo',                    'md',  '/foo.md' ],
        [ 'foo/.',                   'md',  'foo.md' ],
        [ 'a.d/foo',                 'md',  'a.d/foo.md' ],
        [ 'C:/pathwithoutextension', 'old', 'C:/pathwithoutextension.old' ],
    ],

    "remove extension" => [
        [ 'foo.txt',                      undef, 'foo' ],
        [ 'foo.txt',                      '',    'foo' ],
        [ 'foo.txt',                      '.',   'foo' ],
        [ 'foo.tar.gz',                   undef, 'foo.tar' ],
        [ 'foo.',                         undef, 'foo' ],
        [ 'a.d/foo.txt',                  undef, 'a.d/foo' ],
        [ 'C:/temp/myfile.com.extension', undef, 'C:/temp/myfile.com' ],
    ],

    "no extension to remove" =>
      [ [ 'foo', undef, 'foo' ], [ 'a.d/foo', undef, 'a.d/foo' ], ],

    "leading periods" => [
        [ '.bashrc',     'md',  '.bashrc.md' ],
        [ '.bashrc',     undef, '.bashrc' ],
        [ '.bashrc',     '',    '.bashrc' ],
        [ 'a/.bashrc',   'md',  'a/.bashrc.md' ],
        [ 'a/.bashrc',   undef, 'a/.bashrc' ],
        [ '.bashrc.bak', 'md',  '.bashrc.md' ],
        [ '.bashrc.bak', undef, '.bashrc' ],
        [ '..foo',       undef, '..foo' ],
        [ '...',         'md',  '....md' ],
        [ 'a/...',       'md',  'a/....md' ],
        [ 'a/...',       undef, 'a/...' ],
    ],

    "literal tilde" => [ [ './~.txt', 'md', './~.md' ], [ './~.txt', undef, './~' ], ],
);

while (@cases) {
    my ( $subtest, $tests ) = splice( @cases, 0, 2 );
    subtest $subtest => sub {
        for my $t (@$tests) {
            my ( $path, $extension, $expected ) = @$t;
            my $label = sprintf( "%s with extension %s",
                $path, defined $extension ? "'$extension'" : 'undef' );
            is( path($path)->with_extension($extension), $expected, $label );
        }
    };
}

subtest "no filename" => sub {
    for my $path (qw{. .. ../.. /}) {
        for my $extension ( 'md', undef ) {
            like(
                exception { path($path)->with_extension($extension) },
                qr/Error with_extension on '\Q$path\E': path has no filename/,
                "$path throws with extension " . ( defined $extension ? "'$extension'" : 'undef' )
            );
        }
    }
};

subtest "original object is unchanged" => sub {
    my $path = path('foo.txt');
    $path->with_extension('md');
    is( $path, 'foo.txt', "still has its extension" );
};

done_testing;
# COPYRIGHT
