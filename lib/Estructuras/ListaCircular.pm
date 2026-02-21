package Estructuras::ListaCircular;
use strict;
use warnings;
use lib '../';
use Estructuras::Nodo;

sub new {
    my ($class) = @_;
    my $self = {
        head => undef,
        size => 0
    };
    bless $self, $class;
    return $self;
}

sub agregar {
    my ($self, $data) = @_;
    
    my $nuevo = Estructuras::Nodo->new($data);
    
    if (!defined $self->{head}) {
        $self->{head} = $nuevo;
        $nuevo->set_next($nuevo);  # Apunta a sí mismo
    } else {
        # Encontrar el último nodo
        my $actual = $self->{head};
        while ($actual->get_next() != $self->{head}) {
            $actual = $actual->get_next();
        }
        
        # Insertar al final
        $actual->set_next($nuevo);
        $nuevo->set_next($self->{head});
    }
    
    $self->{size}++;
}

sub recorrer {
    my ($self, $callback) = @_;
    return unless defined $self->{head};
    
    my $actual = $self->{head};
    do {
        $callback->($actual->get_data());
        $actual = $actual->get_next();
    } while ($actual != $self->{head});
}

sub get_size {
    return $_[0]->{size};
}

sub esta_vacia {
    return !defined $_[0]->{head};
}

1;