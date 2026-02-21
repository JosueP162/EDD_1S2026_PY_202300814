package Estructuras::Nodo;
use strict;
use warnings;

sub new {
    my ($class, $data) = @_;
    my $self = {
        data => $data,
        next => undef,
        prev => undef
    };
    bless $self, $class;
    return $self;
}

sub get_data { return $_[0]->{data}; }
sub set_data { $_[0]->{data} = $_[1]; }
sub get_next { return $_[0]->{next}; }
sub set_next { $_[0]->{next} = $_[1]; }
sub get_prev { return $_[0]->{prev}; }
sub set_prev { $_[0]->{prev} = $_[1]; }

1;