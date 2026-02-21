package Servicios::ServicioArchivos;
use strict;
use warnings;
use JSON;

sub new {
    my ($class) = @_;
    my $self = {};
    bless $self, $class;
    return $self;
}

sub cargar_csv_medicamentos {
    my ($self, $archivo, $callback) = @_;
    
    open(my $fh, '<', $archivo) or die "No se puede abrir $archivo: $!";
    
    my $primera_linea = 1;
    my $contador = 0;
    
    while (my $linea = <$fh>) {
        if ($primera_linea) {
            $primera_linea = 0;
            next;
        }
        
        chomp $linea;
        my @campos = split(',', $linea);
        
        next unless @campos >= 8;
        
        my %datos = (
            codigo            => $campos[0],
            nombre            => $campos[1],
            principio_activo  => $campos[2],
            laboratorio       => $campos[3],
            precio            => $campos[4],
            cantidad          => $campos[5],
            fecha_vencimiento => $campos[6],
            nivel_minimo      => $campos[7]
        );
        
        $callback->(\%datos);
        $contador++;
    }
    
    close($fh);
    return $contador;
}

sub cargar_usuarios_json {
    my ($self, $archivo) = @_;
    
    open(my $fh, '<', $archivo) or die "No se puede abrir $archivo: $!";
    my $json_text = do { local $/; <$fh> };
    close($fh);
    
    my $datos = decode_json($json_text);
    return $datos->{usuarios};
}

sub guardar_json {
    my ($self, $archivo, $datos) = @_;
    
    open(my $fh, '>', $archivo) or die "No se puede crear $archivo: $!";
    print $fh encode_json($datos);
    close($fh);
    
    return 1;
}

1;