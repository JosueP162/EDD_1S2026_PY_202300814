package Estructuras::ListaDoble;
use strict;
use warnings;
use lib '../';
use Estructuras::Nodo;

sub new {
    my ($class) = @_;
    my $self = {
        head => undef,
        tail => undef,
        size => 0
    };
    bless $self, $class;
    return $self;
}

# Insertar ordenado por código de medicamento
sub insertar_ordenado {
    my ($self, $medicamento) = @_;
    
    my $nuevo_nodo = Estructuras::Nodo->new($medicamento);
    
    # Si la lista está vacía
    if (!defined $self->{head}) {
        $self->{head} = $nuevo_nodo;
        $self->{tail} = $nuevo_nodo;
        $self->{size}++;
        return 1;
    }
    
    # Si debe ir al inicio
    if ($medicamento->{codigo} lt $self->{head}->get_data()->{codigo}) {
        $nuevo_nodo->set_next($self->{head});
        $self->{head}->set_prev($nuevo_nodo);
        $self->{head} = $nuevo_nodo;
        $self->{size}++;
        return 1;
    }
    
    # Si debe ir al final
    if ($medicamento->{codigo} gt $self->{tail}->get_data()->{codigo}) {
        $nuevo_nodo->set_prev($self->{tail});
        $self->{tail}->set_next($nuevo_nodo);
        $self->{tail} = $nuevo_nodo;
        $self->{size}++;
        return 1;
    }
    
    # Buscar posición correcta
    my $actual = $self->{head};
    while (defined $actual->get_next() && 
           $actual->get_next()->get_data()->{codigo} lt $medicamento->{codigo}) {
        $actual = $actual->get_next();
    }
    
    # Insertar en la posición encontrada
    $nuevo_nodo->set_next($actual->get_next());
    $nuevo_nodo->set_prev($actual);
    
    if (defined $actual->get_next()) {
        $actual->get_next()->set_prev($nuevo_nodo);
    } else {
        $self->{tail} = $nuevo_nodo;
    }
    
    $actual->set_next($nuevo_nodo);
    $self->{size}++;
    return 1;
}

# Buscar medicamento por código
sub buscar {
    my ($self, $codigo) = @_;
    
    my $actual = $self->{head};
    while (defined $actual) {
        if ($actual->get_data()->{codigo} eq $codigo) {
            return $actual->get_data();
        }
        $actual = $actual->get_next();
    }
    return undef;
}

# Actualizar cantidad de medicamento
sub actualizar_cantidad {
    my ($self, $codigo, $cantidad) = @_;
    
    my $medicamento = $self->buscar($codigo);
    if (defined $medicamento) {
        $medicamento->{cantidad} += $cantidad;
        return 1;
    }
    return 0;
}

# Eliminar medicamento por código
sub eliminar {
    my ($self, $codigo) = @_;
    
    return 0 unless defined $self->{head};
    
    my $actual = $self->{head};
    
    while (defined $actual) {
        if ($actual->get_data()->{codigo} eq $codigo) {
            # Eliminar el nodo
            if (defined $actual->get_prev()) {
                $actual->get_prev()->set_next($actual->get_next());
            } else {
                $self->{head} = $actual->get_next();
            }
            
            if (defined $actual->get_next()) {
                $actual->get_next()->set_prev($actual->get_prev());
            } else {
                $self->{tail} = $actual->get_prev();
            }
            
            $self->{size}--;
            return 1;
        }
        $actual = $actual->get_next();
    }
    
    return 0;
}

# Recorrer la lista (Iterator pattern)
sub recorrer {
    my ($self, $callback) = @_;
    
    my $actual = $self->{head};
    while (defined $actual) {
        $callback->($actual->get_data());
        $actual = $actual->get_next();
    }
}

# Recorrer hacia atrás
sub recorrer_reversa {
    my ($self, $callback) = @_;
    
    my $actual = $self->{tail};
    while (defined $actual) {
        $callback->($actual->get_data());
        $actual = $actual->get_prev();
    }
}

# Obtener tamaño
sub get_size {
    return $_[0]->{size};
}

# Verificar si está vacía
sub esta_vacia {
    return !defined $_[0]->{head};
}

# Generar reporte Graphviz - ¡MÉTODO COMPLETO!
sub generar_dot {
    my ($self) = @_;
    
    # Si está vacía
    if ($self->esta_vacia()) {
        return "digraph ListaDoble {\n" .
               "    label=\"Inventario vacío\";\n" .
               "    node [shape=box];\n" .
               "    empty [label=\"No hay medicamentos\" style=dashed];\n" .
               "}\n";
    }
    
    my $dot = "digraph ListaDoble {\n";
    $dot .= "    rankdir=LR;\n";
    $dot .= "    node [shape=record style=filled];\n";
    $dot .= "    edge [penwidth=2];\n\n";
    
    # Nodo head
    $dot .= "    head [label=\"HEAD\" shape=box style=filled fillcolor=gray];\n";
    $dot .= "    tail [label=\"TAIL\" shape=box style=filled fillcolor=gray];\n\n";
    
    my $actual = $self->{head};
    my $index = 0;
    
    # Crear nodos
    while (defined $actual) {
        my $med = $actual->get_data();
        my $color = $self->_obtener_color_medicamento($med);
        
        $dot .= "    node$index [label=\"{";
        $dot .= "{Código|$med->{codigo}}|";
        $dot .= "{Nombre|$med->{nombre}}|";
        $dot .= "{Laboratorio|$med->{laboratorio}}|";
        $dot .= "{Cantidad|$med->{cantidad}}|";
        $dot .= "{Precio|Q$med->{precio}}|";
        $dot .= "{Vencimiento|$med->{fecha_vencimiento}}|";
        $dot .= "{Nivel Mín|$med->{nivel_minimo}}";
        $dot .= "}\" fillcolor=\"$color\"];\n";
        
        $actual = $actual->get_next();
        $index++;
    }
    
    $dot .= "\n    // Conexiones HEAD\n";
    $dot .= "    head -> node0 [color=blue];\n\n";
    
    $dot .= "    // Conexiones bidireccionales entre nodos\n";
    for my $i (0 .. $index - 2) {
        my $next = $i + 1;
        $dot .= "    node$i -> node$next [color=blue dir=forward];\n";
        $dot .= "    node$next -> node$i [color=red dir=forward];\n";
    }
    
    $dot .= "\n    // Conexión TAIL\n";
    $dot .= "    tail -> node" . ($index - 1) . " [color=blue dir=back];\n";
    
    # Leyenda
    $dot .= "\n    // Leyenda\n";
    $dot .= "    subgraph cluster_legend {\n";
    $dot .= "        label=\"Leyenda\";\n";
    $dot .= "        style=filled;\n";
    $dot .= "        color=lightgrey;\n";
    $dot .= "        leg_green [label=\"Stock Normal\" style=filled fillcolor=lightgreen shape=box];\n";
    $dot .= "        leg_yellow [label=\"Próximo a Vencer\" style=filled fillcolor=yellow shape=box];\n";
    $dot .= "        leg_red [label=\"Stock Bajo\" style=filled fillcolor=red shape=box];\n";
    $dot .= "        leg_orange [label=\"Vencido\" style=filled fillcolor=orange shape=box];\n";
    $dot .= "    }\n";
    
    $dot .= "\n    label=\"Lista Doblemente Enlazada - Inventario de Medicamentos\\n";
    $dot .= "Total: " . $self->{size} . " medicamentos\";\n";
    $dot .= "    fontsize=20;\n";
    $dot .= "    fontname=\"Arial Bold\";\n";
    $dot .= "}\n";
    
    return $dot;
}

sub _obtener_color_medicamento {
    my ($self, $med) = @_;
    
    # Naranja si está vencido
    my ($year, $mon, $day) = (localtime)[5,4,3];
    $year += 1900;
    $mon += 1;
    my $fecha_actual = sprintf("%04d-%02d-%02d", $year, $mon, $day);
    return "orange" if $med->{fecha_vencimiento} lt $fecha_actual;
    
    # Rojo si está bajo el nivel mínimo
    return "red" if $med->{cantidad} < $med->{nivel_minimo};
    
    # Amarillo si está próximo a vencer (simulación - antes de abril 2026)
    return "yellow" if $med->{fecha_vencimiento} lt "2026-04-15";
    
    # Verde si todo está bien
    return "lightgreen";
}

1;