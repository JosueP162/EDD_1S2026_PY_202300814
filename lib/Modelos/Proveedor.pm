package Modelos::Proveedor;
use strict;
use warnings;

sub new {
    my ($class, %args) = @_;
    my $self = {
        nit       => $args{nit},
        nombre    => $args{nombre},
        contacto  => $args{contacto},
        telefono  => $args{telefono},
        direccion => $args{direccion}
    };
    bless $self, $class;
    return $self;
}

sub get_nit { $_[0]->{nit} }
sub get_nombre { $_[0]->{nombre} }
sub get_contacto { $_[0]->{contacto} }
sub get_telefono { $_[0]->{telefono} }
sub get_direccion { $_[0]->{direccion} }

sub to_string {
    my ($self) = @_;
    return "NIT: $self->{nit}\n" .
           "Empresa: $self->{nombre}\n" .
           "Contacto: $self->{contacto}\n" .
           "Teléfono: $self->{telefono}\n" .
           "Dirección: $self->{direccion}";
}

1;