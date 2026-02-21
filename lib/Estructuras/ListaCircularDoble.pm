package Estructuras::ListaCircularDoble;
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

# Agregar al final (para solicitudes)
sub agregar {
    my ($self, $solicitud) = @_;
    
    my $nuevo_nodo = Estructuras::Nodo->new($solicitud);
    
    if (!defined $self->{head}) {
        # Primera solicitud - se apunta a sí misma
        $self->{head} = $nuevo_nodo;
        $nuevo_nodo->set_next($nuevo_nodo);
        $nuevo_nodo->set_prev($nuevo_nodo);
    } else {
        # Insertar al final (antes del head)
        my $tail = $self->{head}->get_prev();
        
        $nuevo_nodo->set_next($self->{head});
        $nuevo_nodo->set_prev($tail);
        $tail->set_next($nuevo_nodo);
        $self->{head}->set_prev($nuevo_nodo);
    }
    
    $self->{size}++;
    return 1;
}

# Obtener primera solicitud sin eliminar (PEEK)
sub obtener_primera {
    my ($self) = @_;
    return undef unless defined $self->{head};
    return $self->{head}->get_data();
}

# Eliminar primera solicitud (DEQUEUE)
sub eliminar_primera {
    my ($self) = @_;
    return undef unless defined $self->{head};
    
    my $data = $self->{head}->get_data();
    
    if ($self->{size} == 1) {
        # Único elemento
        $self->{head} = undef;
    } else {
        # Múltiples elementos
        my $tail = $self->{head}->get_prev();
        my $nuevo_head = $self->{head}->get_next();
        
        $tail->set_next($nuevo_head);
        $nuevo_head->set_prev($tail);
        $self->{head} = $nuevo_head;
    }
    
    $self->{size}--;
    return $data;
}

# Recorrer la lista
sub recorrer {
    my ($self, $callback) = @_;
    return unless defined $self->{head};
    
    my $actual = $self->{head};
    my $count = 0;
    
    do {
        $callback->($actual->get_data());
        $actual = $actual->get_next();
        $count++;
    } while ($actual != $self->{head} && $count < $self->{size});
}

# Buscar solicitud por número
sub buscar {
    my ($self, $numero) = @_;
    return undef unless defined $self->{head};
    
    my $actual = $self->{head};
    do {
        return $actual->get_data() if $actual->get_data()->{numero} == $numero;
        $actual = $actual->get_next();
    } while ($actual != $self->{head});
    
    return undef;
}

# Obtener tamaño
sub get_size {
    return $_[0]->{size};
}

# Verificar si está vacía
sub esta_vacia {
    return !defined $_[0]->{head};
}

# Generar DOT para Graphviz - ¡MÉTODO COMPLETO!
sub generar_dot {
    my ($self) = @_;
    
    # Si está vacía
    if ($self->esta_vacia()) {
        return "digraph ListaCircularDoble {\n" .
               "    label=\"No hay solicitudes pendientes\";\n" .
               "    node [shape=circle];\n" .
               "    empty [label=\"Cola vacía\" style=dashed];\n" .
               "}\n";
    }
    
    my $dot = "digraph ListaCircularDoble {\n";
    $dot .= "    rankdir=LR;\n";
    $dot .= "    node [shape=circle style=filled];\n";
    $dot .= "    edge [penwidth=2];\n\n";
    
    my $actual = $self->{head};
    my $index = 0;
    my @indices;
    my @colores;
    
    # Crear nodos
    do {
        my $sol = $actual->get_data();
        
        # Color según prioridad
        my $color = $self->_obtener_color_prioridad($sol->{prioridad});
        push @colores, $color;
        
        $dot .= "    node$index [label=\"Solicitud #$sol->{numero}\\n";
        $dot .= "$sol->{departamento}\\n";
        $dot .= "$sol->{nombre_med}\\n";
        $dot .= "Cantidad: $sol->{cantidad}\\n";
        $dot .= "Prioridad: $sol->{prioridad}\" fillcolor=\"$color\"];\n";
        
        push @indices, $index;
        $actual = $actual->get_next();
        $index++;
    } while ($actual != $self->{head});
    
    # Conexiones circulares bidireccionales
    $dot .= "\n    // Conexiones hacia adelante (azul)\n";
    for my $i (0 .. $#indices) {
        my $next = ($i + 1) % scalar(@indices);
        $dot .= "    node$i -> node$next [color=blue];\n";
    }
    
    $dot .= "\n    // Conexiones hacia atrás (rojo)\n";
    for my $i (0 .. $#indices) {
        my $prev = ($i - 1 + scalar(@indices)) % scalar(@indices);
        $dot .= "    node$i -> node$prev [color=red style=dashed];\n";
    }
    
    # Indicador de HEAD
    $dot .= "\n    // Indicador HEAD\n";
    $dot .= "    head [label=\"HEAD\\n(Siguiente)\" shape=box style=filled fillcolor=gray];\n";
    $dot .= "    head -> node0 [color=green penwidth=3];\n";
    
    # Leyenda
    $dot .= "\n    // Leyenda\n";
    $dot .= "    subgraph cluster_legend {\n";
    $dot .= "        label=\"Prioridad\";\n";
    $dot .= "        style=filled;\n";
    $dot .= "        color=lightgrey;\n";
    $dot .= "        leg_urgent [label=\"Urgente\" style=filled fillcolor=red shape=box];\n";
    $dot .= "        leg_high [label=\"Alta\" style=filled fillcolor=orange shape=box];\n";
    $dot .= "        leg_med [label=\"Media\" style=filled fillcolor=yellow shape=box];\n";
    $dot .= "        leg_low [label=\"Baja\" style=filled fillcolor=lightblue shape=box];\n";
    $dot .= "    }\n";
    
    $dot .= "\n    label=\"Lista Circular Doblemente Enlazada - Solicitudes Pendientes\\n";
    $dot .= "Total: " . $self->{size} . " solicitudes\";\n";
    $dot .= "    fontsize=20;\n";
    $dot .= "    fontname=\"Arial Bold\";\n";
    $dot .= "}\n";
    
    return $dot;
}

sub _obtener_color_prioridad {
    my ($self, $prioridad) = @_;
    
    return "red" if $prioridad eq 'urgente';
    return "orange" if $prioridad eq 'alta';
    return "yellow" if $prioridad eq 'media';
    return "lightblue" if $prioridad eq 'baja';
    return "white";  # default
}

1;