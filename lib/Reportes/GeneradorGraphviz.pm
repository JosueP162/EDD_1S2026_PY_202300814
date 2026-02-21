package Reportes::GeneradorGraphviz;
use strict;
use warnings;

sub new {
    my ($class) = @_;
    my $self = {};
    bless $self, $class;
    return $self;
}

sub guardar_y_compilar {
    my ($self, $nombre_base, $codigo_dot, $titulo) = @_;
    
    # Crear directorio si no existe
    unless (-d 'reportes') {
        mkdir 'reportes' or die "No se puede crear directorio reportes: $!";
    }
    
    # Guardar archivo .dot
    my $archivo_dot = "$nombre_base.dot";
    open(my $fh, '>', $archivo_dot) or die "No se puede crear $archivo_dot: $!";
    print $fh $codigo_dot;
    close($fh);
    
    # Compilar a PNG
    my $archivo_png = "$nombre_base.png";
    my $comando = "dot -Tpng \"$archivo_dot\" -o \"$archivo_png\"";
    
    my $resultado = system($comando);
    
    if ($resultado != 0) {
        warn "⚠️  Advertencia: No se pudo generar la imagen PNG\n";
        warn "    Asegúrese de tener Graphviz instalado\n";
        return 0;
    }
    
    return 1;
}

sub compilar_a_pdf {
    my ($self, $nombre_base, $codigo_dot) = @_;
    
    my $archivo_dot = "$nombre_base.dot";
    open(my $fh, '>', $archivo_dot) or die $!;
    print $fh $codigo_dot;
    close($fh);
    
    my $archivo_pdf = "$nombre_base.pdf";
    system("dot -Tpdf \"$archivo_dot\" -o \"$archivo_pdf\"");
}

1;