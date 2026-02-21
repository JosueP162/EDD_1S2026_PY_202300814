package Estructuras::MatrizDispersa;
use strict;
use warnings;

# Nodo interno para la matriz
package Estructuras::MatrizDispersa::NodoMatriz;

sub new {
    my ($class, $fila, $columna, $valor) = @_;
    my $self = {
        fila           => $fila,
        columna        => $columna,
        valor          => $valor,
        siguiente_fila => undef,
        siguiente_col  => undef
    };
    bless $self, $class;
    return $self;
}

# Getters
sub get_fila { $_[0]->{fila} }
sub get_columna { $_[0]->{columna} }
sub get_valor { $_[0]->{valor} }
sub get_siguiente_fila { $_[0]->{siguiente_fila} }
sub get_siguiente_col { $_[0]->{siguiente_col} }

# Setters
sub set_siguiente_fila { $_[0]->{siguiente_fila} = $_[1]; }
sub set_siguiente_col { $_[0]->{siguiente_col} = $_[1]; }

package Estructuras::MatrizDispersa;

sub new {
    my ($class) = @_;
    my $self = {
        filas    => {},  # Hash: laboratorio -> primer nodo de esa fila
        columnas => {}   # Hash: medicamento -> primer nodo de esa columna
    };
    bless $self, $class;
    return $self;
}

sub insertar {
    my ($self, $laboratorio, $medicamento, $datos) = @_;
    
    # Crear cabeceras si no existen
    $self->{filas}{$laboratorio} = undef unless exists $self->{filas}{$laboratorio};
    $self->{columnas}{$medicamento} = undef unless exists $self->{columnas}{$medicamento};
    
    # Crear nuevo nodo
    my $nuevo = Estructuras::MatrizDispersa::NodoMatriz->new($laboratorio, $medicamento, $datos);
    
    # Insertar en la fila
    $self->_insertar_en_fila($nuevo, $laboratorio);
    
    # Insertar en la columna
    $self->_insertar_en_columna($nuevo, $medicamento);
    
    return 1;
}

sub _insertar_en_fila {
    my ($self, $nodo, $laboratorio) = @_;
    
    # Si la fila está vacía
    if (!defined $self->{filas}{$laboratorio}) {
        $self->{filas}{$laboratorio} = $nodo;
        return;
    }
    
    my $actual = $self->{filas}{$laboratorio};
    
    # Si debe ir al inicio
    if ($nodo->get_columna() lt $actual->get_columna()) {
        $nodo->set_siguiente_col($actual);
        $self->{filas}{$laboratorio} = $nodo;
        return;
    }
    
    # Buscar posición
    while (defined $actual->get_siguiente_col() && 
           $actual->get_siguiente_col()->get_columna() lt $nodo->get_columna()) {
        $actual = $actual->get_siguiente_col();
    }
    
    # Insertar
    $nodo->set_siguiente_col($actual->get_siguiente_col());
    $actual->set_siguiente_col($nodo);
}

sub _insertar_en_columna {
    my ($self, $nodo, $medicamento) = @_;
    
    # Si la columna está vacía
    if (!defined $self->{columnas}{$medicamento}) {
        $self->{columnas}{$medicamento} = $nodo;
        return;
    }
    
    my $actual = $self->{columnas}{$medicamento};
    
    # Si debe ir al inicio
    if ($nodo->get_fila() lt $actual->get_fila()) {
        $nodo->set_siguiente_fila($actual);
        $self->{columnas}{$medicamento} = $nodo;
        return;
    }
    
    # Buscar posición
    while (defined $actual->get_siguiente_fila() && 
           $actual->get_siguiente_fila()->get_fila() lt $nodo->get_fila()) {
        $actual = $actual->get_siguiente_fila();
    }
    
    # Insertar
    $nodo->set_siguiente_fila($actual->get_siguiente_fila());
    $actual->set_siguiente_fila($nodo);
}

sub consultar_medicamento {
    my ($self, $medicamento) = @_;
    
    return [] unless exists $self->{columnas}{$medicamento};
    return [] unless defined $self->{columnas}{$medicamento};
    
    my @resultados;
    my $actual = $self->{columnas}{$medicamento};
    
    while (defined $actual) {
        my $valor = $actual->get_valor();
        push @resultados, {
            laboratorio => $actual->get_fila(),
            precio      => $valor->{precio},
            cantidad    => $valor->{cantidad},
            codigo      => $valor->{codigo}
        };
        $actual = $actual->get_siguiente_fila();
    }
    
    return \@resultados;
}

sub consultar_laboratorio {
    my ($self, $laboratorio) = @_;
    
    return [] unless exists $self->{filas}{$laboratorio};
    return [] unless defined $self->{filas}{$laboratorio};
    
    my @resultados;
    my $actual = $self->{filas}{$laboratorio};
    
    while (defined $actual) {
        my $valor = $actual->get_valor();
        push @resultados, {
            medicamento => $actual->get_columna(),
            precio      => $valor->{precio},
            cantidad    => $valor->{cantidad},
            codigo      => $valor->{codigo}
        };
        $actual = $actual->get_siguiente_col();
    }
    
    return \@resultados;
}

sub generar_dot {
    my ($self) = @_;
    
    my $dot = "digraph MatrizDispersa {\n";
    $dot .= "    rankdir=TB;\n";
    $dot .= "    node [shape=box];\n";
    $dot .= "    splines=ortho;\n\n";
    
    my @labs = sort keys %{$self->{filas}};
    my @meds = sort keys %{$self->{columnas}};
    
    return "digraph { label=\"Matriz vacía\" }" if @labs == 0 || @meds == 0;
    
    # Nodo raíz
    $dot .= "    raiz [label=\"MATRIZ\" style=filled fillcolor=gray];\n\n";
    
    # Cabeceras de laboratorios (filas)
    $dot .= "    // Cabeceras de Laboratorios (Filas)\n";
    $dot .= "    subgraph cluster_labs {\n";
    $dot .= "        label=\"Laboratorios\";\n";
    $dot .= "        style=filled;\n";
    $dot .= "        color=lightblue;\n";
    foreach my $lab (@labs) {
        my $id = $self->_sanitizar_id($lab);
        $dot .= "        lab_$id [label=\"$lab\" style=filled fillcolor=lightblue];\n";
    }
    $dot .= "    }\n\n";
    
    # Cabeceras de medicamentos (columnas)
    $dot .= "    // Cabeceras de Medicamentos (Columnas)\n";
    $dot .= "    subgraph cluster_meds {\n";
    $dot .= "        label=\"Medicamentos\";\n";
    $dot .= "        style=filled;\n";
    $dot .= "        color=lightgreen;\n";
    foreach my $med (@meds) {
        my $id = $self->_sanitizar_id($med);
        $dot .= "        med_$id [label=\"$med\" style=filled fillcolor=lightgreen];\n";
    }
    $dot .= "    }\n\n";
    
    # Nodos de valores
    $dot .= "    // Nodos de Valores\n";
    my $nodo_id = 0;
    my %nodos_map;  # Para mapear (lab, med) -> nodo_id
    
    foreach my $lab (@labs) {
        my $actual = $self->{filas}{$lab};
        while (defined $actual) {
            my $med = $actual->get_columna();
            my $valor = $actual->get_valor();
            
            my $lab_id = $self->_sanitizar_id($lab);
            my $med_id = $self->_sanitizar_id($med);
            
            $dot .= "    nodo_$nodo_id [label=\"Q$valor->{precio}\\nCant: $valor->{cantidad}\\n$valor->{codigo}\" ";
            $dot .= "shape=circle style=filled fillcolor=yellow];\n";
            
            # Guardar mapeo
            $nodos_map{"$lab|$med"} = $nodo_id;
            
            # Conectar con cabeceras
            $dot .= "    lab_$lab_id -> nodo_$nodo_id [color=blue];\n";
            $dot .= "    med_$med_id -> nodo_$nodo_id [color=green];\n";
            
            $nodo_id++;
            $actual = $actual->get_siguiente_col();
        }
    }
    
    # Conexiones entre nodos en filas
    $dot .= "\n    // Conexiones en Filas\n";
    foreach my $lab (@labs) {
        my $actual = $self->{filas}{$lab};
        my $anterior_id = undef;
        
        while (defined $actual) {
            my $med = $actual->get_columna();
            my $id = $nodos_map{"$lab|$med"};
            
            if (defined $anterior_id) {
                $dot .= "    nodo_$anterior_id -> nodo_$id [color=red style=dashed];\n";
            }
            
            $anterior_id = $id;
            $actual = $actual->get_siguiente_col();
        }
    }
    
    # Conexiones entre nodos en columnas
    $dot .= "\n    // Conexiones en Columnas\n";
    foreach my $med (@meds) {
        my $actual = $self->{columnas}{$med};
        my $anterior_id = undef;
        
        while (defined $actual) {
            my $lab = $actual->get_fila();
            my $id = $nodos_map{"$lab|$med"};
            
            if (defined $anterior_id) {
                $dot .= "    nodo_$anterior_id -> nodo_$id [color=purple style=dashed];\n";
            }
            
            $anterior_id = $id;
            $actual = $actual->get_siguiente_fila();
        }
    }
    
    $dot .= "\n    label=\"Matriz Dispersa - Comparación de Precios\";\n";
    $dot .= "    fontsize=16;\n";
    $dot .= "}\n";
    
    return $dot;
}

sub _sanitizar_id {
    my ($self, $texto) = @_;
    $texto =~ s/[^a-zA-Z0-9]/_/g;
    return $texto;
}

1;