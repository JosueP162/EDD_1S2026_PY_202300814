package Servicios::ServicioSolicitudes;
use strict;
use warnings;
use lib '../';
use Estructuras::ListaCircularDoble;
use Modelos::Solicitud;

my $instancia;

sub new {
    my ($class) = @_;
    return $instancia if defined $instancia;
    
    my $self = {
        solicitudes_pendientes => Estructuras::ListaCircularDoble->new(),
        historial => {}  # Hash: departamento -> array de solicitudes
    };
    bless $self, $class;
    $instancia = $self;
    return $self;
}

sub crear_solicitud {
    my ($self, $solicitud) = @_;
    
    $self->{solicitudes_pendientes}->agregar($solicitud);
    
    # Agregar al historial del departamento
    my $depto = $solicitud->get_departamento();
    $self->{historial}{$depto} ||= [];
    push @{$self->{historial}{$depto}}, $solicitud;
    
    return 1;
}

sub obtener_primera_pendiente {
    my ($self) = @_;
    return $self->{solicitudes_pendientes}->obtener_primera();
}

sub procesar_primera_solicitud {
    my ($self, $aprobada) = @_;
    
    my $solicitud = $self->{solicitudes_pendientes}->eliminar_primera();
    return undef unless defined $solicitud;
    
    if ($aprobada) {
        $solicitud->aprobar();
    } else {
        $solicitud->rechazar();
    }
    
    return $solicitud;
}

sub contar_pendientes {
    my ($self) = @_;
    return $self->{solicitudes_pendientes}->get_size();
}

sub obtener_historial_departamento {
    my ($self, $departamento) = @_;
    return $self->{historial}{$departamento} || [];
}

sub get_lista_solicitudes {
    return $_[0]->{solicitudes_pendientes};
}

1;