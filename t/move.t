use 5.008001;
use strict;
use warnings;
use Test::More 0.96;

# Must be installed before File::Copy is compiled.
my $rename_fails;
my $num_forced_failures = 0;

BEGIN {
    require Errno;
    no warnings 'once';
    *CORE::GLOBAL::rename = sub ($$) {
        if ($rename_fails) {
            $num_forced_failures++;
            $! = Errno::EXDEV();
            return 0;
        }
        return CORE::rename( $_[0], $_[1] );
    };
}

use lib 't/lib';
use TestUtils qw/exception has_symlinks/;

use Path::Tiny;

# Only basic cases run on Windows. How it renames a directory onto an existing
# path, renames symlinks, or falls back to copying hasn't been characterized.
my $IS_WIN32      = $^O eq 'MSWin32';
my $TEST_SYMLINKS = !$IS_WIN32 && has_symlinks();

# See https://github.com/dagolden/Path-Tiny/issues/307
#
# Every case starts from a fresh copy of this tree:
#
#   a/b/            empty directory inside a non-empty one
#   c/d/k           the directory that gets moved
#   has_c/c/z       non-empty directory that already has a "c"
#   file            plain file
#   other           plain file
#   has_file/file   file with the same name as "file"
#   has_dir/file/   empty directory with the same name as "file"
#   to_ab, to_a, to_c, to_file    symlinks to the above
#   dangling        symlink to a missing file
#
# Case fields:
#
#   lands   where the source ends up; omitted if move() must throw and leave
#           the tree unchanged

my @dir_to_new_name_cases = (
    {
        label => "dir to new name",
        from  => 'c',
        to    => 'new',
        lands => 'new',
    },
    {
        label => "dir to new name in another dir",
        from  => 'c',
        to    => 'a/b/x',
        lands => 'a/b/x',
    },
);

my @directory_cases = (
    {
        label => "dir to new name with trailing slash",
        from  => 'c',
        to    => 'new/',
        lands => 'new',
    },
    {
        label => "dir to new name, missing parent",
        from  => 'c',
        to    => 'a/b/x/y',
    },
    {
        label => "dir to non-empty dir",
        from  => 'c',
        to    => 'a',
    },
    {
        label => "dir to non-empty dir with an entry of the same name",
        from  => 'c',
        to    => 'has_c',
    },
    {
        label => "dir to empty dir replaces it, not moves into it",
        from  => 'c',
        to    => 'a/b',
        lands => 'a/b',
    },
    {
        label => "dir to existing file",
        from  => 'c',
        to    => 'file',
    },
    {
        label => "dir to itself",
        from  => 'c',
        to    => 'c',
        lands => 'c',
    },
    {
        label => "dir to its own descendant",
        from  => 'c',
        to    => 'c/d/x',
    },
);

my @file_cases = (
    {
        label => "file to new name",
        from  => 'file',
        to    => 'new',
        lands => 'new',
    },
    {
        label => "file to existing file replaces it",
        from  => 'file',
        to    => 'other',
        lands => 'other',
    },
    {
        label => "file to dir",
        from  => 'file',
        to    => 'a',
        lands => 'a/file',
    },
    {
        label => "file to dir with a file of the same name replaces it",
        from  => 'file',
        to    => 'has_file',
        lands => 'has_file/file',
    },
    {
        label => "file to dir with a dir of the same name",
        from  => 'file',
        to    => 'has_dir',
    },
    {
        label => "file to its own parent dir",
        from  => 'c/d/k',
        to    => 'c/d',
        lands => 'c/d/k',
    },
);

my @symlink_cases = (
    {
        label => "dir to symlink to empty dir",
        from  => 'c',
        to    => 'to_ab',
    },
    {
        label => "dir to symlink to non-empty dir",
        from  => 'c',
        to    => 'to_a',
    },
    {
        label => "dir to symlink to file",
        from  => 'c',
        to    => 'to_file',
    },
    {
        label => "dir to dangling symlink",
        from  => 'c',
        to    => 'dangling',
    },
    {
        label => "symlink to dir, to new name",
        from  => 'to_c',
        to    => 'new',
        lands => 'new',
    },
    {
        label => "symlink to dir, to empty dir",
        from  => 'to_c',
        to    => 'a/b',
    },
    {
        label => "symlink to dir, to existing file",
        from  => 'to_c',
        to    => 'file',
        lands => 'file',
    },
    {
        label => "symlink to file, to dir",
        from  => 'to_file',
        to    => 'a',
        lands => 'a/to_file',
    },
    {
        label => "file to symlink to dir",
        from  => 'file',
        to    => 'to_a',
        lands => 'to_a/file',
    },
);

# File::Copy falls back to copying when rename() fails, but it can't copy a
# directory.
my @cross_device_cases = (
    {
        label => "dir to new name",
        from  => 'c',
        to    => 'new',
    },
    {
        label => "dir to empty dir",
        from  => 'c',
        to    => 'a/b',
    },
    {
        label => "dir to existing file",
        from  => 'c',
        to    => 'file',
    },
    {
        label => "file to new name",
        from  => 'file',
        to    => 'new',
        lands => 'new',
    },
    {
        label => "file to dir",
        from  => 'file',
        to    => 'a',
        lands => 'a/file',
    },
);

my @cross_device_symlink_cases = (
    {
        label => "symlink to dir, to new name",
        from  => 'to_c',
        to    => 'new',
    },
    {
        label => "symlink to dir, to existing file",
        from  => 'to_c',
        to    => 'file',
    },
);

sub make_tree {
    my $root = Path::Tiny->tempdir;
    $root->child($_)->mkdir for qw{a/b c/d has_c/c has_file has_dir/file};
    $root->child($_)->spew("content of $_")
      for qw{c/d/k has_c/c/z file other has_file/file};
    if ($TEST_SYMLINKS) {
        my %target_of = (
            to_ab    => 'a/b',
            to_a     => 'a',
            to_c     => 'c',
            to_file  => 'file',
            dangling => 'missing',
        );
        for my $link ( keys %target_of ) {
            symlink $root->child( $target_of{$link} ), $root->child($link)
              or die "symlink $link: $!";
        }
    }
    return $root;
}

# Maps each relative path to its type and content. Doesn't follow symlinks.
sub snapshot {
    my ($root) = @_;
    my %entries;
    $root->visit(
        sub {
            my ($path) = @_;
            $entries{ substr( "$path", length("$root/") ) } =
                -l "$path" ? "link to " . readlink("$path")
              : -d "$path" ? "dir"
              :              "file: " . $path->slurp;
        },
        { recurse => 1 }
    );
    return \%entries;
}

# The snapshot expected after moving $from, and all it contains, to $to.
sub relocate {
    my ( $entries, $from, $to ) = @_;
    my ( %kept, %moved );
    for my $path ( keys %$entries ) {
        if ( $path =~ m{\A\Q$from\E(/.*)?\z}s ) {
            $moved{ $to . ( defined $1 ? $1 : '' ) } = $entries->{$path};
        }
        else {
            $kept{$path} = $entries->{$path};
        }
    }
    return { %kept, %moved };
}

sub test_move {
    my ( $case, $cross_device ) = @_;
    my ( $from, $to, $lands ) = @{$case}{qw/from to lands/};

    my $root   = make_tree();
    my $before = snapshot($root);

    my $result;
    $num_forced_failures = 0;
    $rename_fails        = $cross_device;
    my $error = exception { $result = $root->child($from)->move("$root/$to") };
    $rename_fails = 0;
    ok( $num_forced_failures, "rename was forced to fail" ) if $cross_device;

    my $after = snapshot($root);

    if ( defined $lands ) {
        is( $error, '', "move succeeds" );

        # Reaching a file through a symlinked dir changes the real dir.
        ( my $real_lands = $lands ) =~ s{\Ato_a/}{a/};
        is_deeply(
            $after,
            relocate( $before, $from, $real_lands ),
            "source is now at $lands"
        );
        is( $result, "$root/$lands", "returns the new location" );
    }
    else {
        like( $error, qr/Error move on/, "move throws" );
        is_deeply( $after, $before, "tree is unchanged" );
    }
}

sub test_cases {
    my ( $cases, $cross_device ) = @_;
    for my $case (@$cases) {
        subtest $case->{label} => sub { test_move( $case, $cross_device ) };
    }
}

subtest "directories, to a new name" =>
  sub { test_cases( \@dir_to_new_name_cases ) };

subtest "directories, other cases" => sub {
    plan skip_all => "Not tested on Windows" if $IS_WIN32;
    test_cases( \@directory_cases );
};

subtest "files" => sub { test_cases( \@file_cases ) };

subtest "symlinks" => sub {
    plan skip_all => "Symlinks unavailable or not tested" unless $TEST_SYMLINKS;
    test_cases( \@symlink_cases );
};

subtest "rename() fails, as across devices" => sub {
    plan skip_all => "Not tested on Windows" if $IS_WIN32;
    test_cases( \@cross_device_cases,         1 );
    test_cases( \@cross_device_symlink_cases, 1 ) if $TEST_SYMLINKS;
};

done_testing;
# COPYRIGHT
