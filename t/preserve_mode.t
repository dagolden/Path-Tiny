use 5.008001;
use strict;
use warnings;
use Test::More 0.96;

use lib 't/lib';
use TestUtils qw/tempd has_symlinks/;

use Path::Tiny;

{
    my $file = Path::Tiny->tempfile;
    $file->chmod(0640);
    plan skip_all => "Can't set Unix permissions on this OS/filesystem"
      unless ( $file->stat->mode & 07777 ) == 0640;
}

umask 022;

my %writers = (
    spew      => sub { $_[0]->spew("new\n") },
    spew_raw  => sub { $_[0]->spew_raw("new\n") },
    spew_utf8 => sub { $_[0]->spew_utf8("new\n") },
    edit      => sub {
        $_[0]->edit( sub { s/old/new/ } );
    },
    edit_raw => sub {
        $_[0]->edit_raw( sub { s/old/new/ } );
    },
    edit_utf8 => sub {
        $_[0]->edit_utf8( sub { s/old/new/ } );
    },
    edit_lines => sub {
        $_[0]->edit_lines( sub { s/old/new/ } );
    },
    edit_lines_raw => sub {
        $_[0]->edit_lines_raw( sub { s/old/new/ } );
    },
    edit_lines_utf8 => sub {
        $_[0]->edit_lines_utf8( sub { s/old/new/ } );
    },
);

sub mode_is {
    my ( $path, $want, $label ) = @_;
    local $Test::Builder::Level = $Test::Builder::Level + 1;
    is( sprintf( "%04o", $path->stat->mode & 07777 ), sprintf( "%04o", $want ), $label );
}

sub file_with_mode {
    my ( $name, $mode ) = @_;
    my $file = path($name);
    $file->spew("old\n");
    $file->chmod($mode);
    return $file;
}

for my $no_flock ( 0, 1 ) {
    subtest "existing file, PERL_PATH_TINY_NO_FLOCK=$no_flock" => sub {
        my $wd = tempd;
        local $ENV{PERL_PATH_TINY_NO_FLOCK} = $no_flock;
        for my $writer ( sort keys %writers ) {
            # 0666 checks that the umask isn't applied; 0755, that execute bits are kept
            for my $mode ( 0400, 0600, 0666, 0755 ) {
                my $label = sprintf( "%s %04o", $writer, $mode );
                my $file  = file_with_mode( $label, $mode );
                $writers{$writer}->($file);
                mode_is( $file, $mode, "$label: mode kept" );
                is( $file->slurp, "new\n", "$label: content written" );
            }
        }
    };
}

subtest "new file uses umask" => sub {
    my $wd = tempd;
    for my $writer (qw/spew spew_raw spew_utf8/) {
        my $file = path($writer);
        $writers{$writer}->($file);
        mode_is( $file, 0644, $writer );
    }
};

subtest "setuid is dropped" => sub {
    my $wd = tempd;
    # Write no data, as the OS may clear setuid on write, hiding a failure
    my %empty = (
        spew       => sub { $_[0]->spew("") },
        edit_lines => sub {
            $_[0]->edit_lines( sub { $_ = "" } );
        },
    );
    for my $writer ( sort keys %empty ) {
        my $file = file_with_mode( $writer, 04755 );
        plan skip_all => "can't set setuid here" unless $file->stat->mode & 04000;
        $empty{$writer}->($file);
        mode_is( $file, 0755, $writer );
    }
};

subtest "symlink uses mode of its target" => sub {
    plan skip_all => "No symlink support" unless has_symlinks();
    my $wd = tempd;
    for my $writer (qw/spew edit edit_lines/) {
        my $file = file_with_mode( $writer, 0600 );
        my $link = path("$writer-link");
        symlink "$file", "$link" or die "symlink: $!";
        $writers{$writer}->($link);
        ok( -l "$link", "$writer: still a symlink" );
        mode_is( $file, 0600, "$writer: target mode kept" );
        is( $file->slurp, "new\n", "$writer: target written" );
    }
};

for my $no_flock ( 0, 1 ) {
    subtest "temp file creation, PERL_PATH_TINY_NO_FLOCK=$no_flock" => sub {
        my $wd = tempd;
        local $ENV{PERL_PATH_TINY_NO_FLOCK} = $no_flock;

        # Check the mode as soon as the file is opened, before any chmod
        my $filehandle = \&Path::Tiny::filehandle;
        my $created;
        no warnings 'redefine';
        local *Path::Tiny::filehandle = sub {
            my $exclusive = $_[1]{exclusive}; # filehandle() consumes its options
            my $fh        = $filehandle->(@_);
            $created = ( stat $fh )[2] & 07777 if $exclusive;
            return $fh;
        };

        for my $writer (qw/spew edit_lines/) {
            my $file = file_with_mode( $writer, 0600 );
            undef $created;
            $writers{$writer}->($file);
            is( $created, 0600, "$writer: never looser than original" );
        }
    };
}

done_testing;
# COPYRIGHT
