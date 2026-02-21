package Modelos::Solicitud;
use strict;
use warnings;

my $contador_solicitudes = 1;

sub new {
    my ($class, %args) = @_;
    my $self = {
        numero         => $args{numero} || $contador_solicitudes++,
        departamento   => $args{departamento},
        codigo_med     => $args{codigo_med},
        nombre_med     => $args{nombre_med},
        cantidad       => $args{cantidad},
        prioridad      => $args{prioridad},  # urgente, alta, media, baja
        justificacion  => $args{justificacion},
        fecha          => $args{fecha} || localtime(),
        estado         => $args{estado} || 'pendiente'  # pendiente, aprobada, rechazada
    };
    bless $self, $class;
    return $self;
}

sub aprobar { $_[0]->{estado} = 'aprobada'; }
sub rechazar { $_[0]->{estado} = 'rechazada'; }
sub get_numero { $_[0]->{numero} }
sub get_departamento { $_[0]->{departamento} }
sub get_codigo_med { $_[0]->{codigo_med} }
sub get_cantidad { $_[0]->{cantidad} }
sub get_estado { $_[0]->{estado} }

sub to_string {
    my ($self) = @_;
    return "Solicitud #$self->{numero}\n" .
           "Departamento: $self->{departamento}\n" .
           "Medicamento: $self->{nombre_med} ($self->{codigo_med})\n" .
           "Cantidad: $self->{cantidad}\n" .
           "Prioridad: $self->{prioridad}\n" .
           "Estado: $self->{estado}";
}

1;