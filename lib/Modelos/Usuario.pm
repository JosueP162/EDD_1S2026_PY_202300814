package Modelos::Usuario;
use strict;
use warnings;

sub new {
    my ($class, %args) = @_;
    my $self = {
        codigo_depto => $args{codigo_depto},
        nombre_depto => $args{nombre_depto},
        password     => $args{password},
        tipo         => $args{tipo} || 'departamental'  # admin o departamental
    };
    bless $self, $class;
    return $self;
}

sub autenticar {
    my ($self, $codigo, $pass) = @_;
    return ($self->{codigo_depto} eq $codigo && $self->{password} eq $pass);
}

sub get_codigo { $_[0]->{codigo_depto} }
sub get_nombre { $_[0]->{nombre_depto} }
sub get_tipo { $_[0]->{tipo} }

1;