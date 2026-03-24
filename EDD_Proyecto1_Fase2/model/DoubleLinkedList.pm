package DoubleLinkedList;
use strict;
use utf8;
use warnings;

# ============================================================
# DoubleLinkedList.pm - Lista doblemente enlazada
# Para inventario de medicamentos (prefijo MED)
# Ordenada por código
# ============================================================

sub new {
    my ($class) = @_;
    return bless { head => undef, tail => undef, size => 0 }, $class;
}

sub _new_node {
    my ($codigo, $nombre, $principio_activo, $fabricante, $precio, $cantidad, $fecha_venc, $nivel_minimo) = @_;
    return {
        codigo          => $codigo,
        nombre          => $nombre,
        principio_activo => $principio_activo // 'N/A',
        fabricante      => $fabricante,
        precio          => $precio + 0,
        cantidad        => $cantidad + 0,
        fecha_venc      => $fecha_venc // 'N/A',
        nivel_minimo    => $nivel_minimo + 0,
        prev            => undef,
        next            => undef,
    };
}

# --- Insertar manteniendo orden por código ---
sub insert {
    my ($self, $codigo, $nombre, $principio, $fabricante, $precio, $cantidad, $fecha, $nivel_min) = @_;

    # Verificar duplicado
    my $exists = $self->search($codigo);
    return (0, "El medicamento '$codigo' ya existe.") if defined $exists;

    my $new_node = _new_node($codigo, $nombre, $principio, $fabricante, $precio, $cantidad, $fecha, $nivel_min);

    # Lista vacía
    if (!defined $self->{head}) {
        $self->{head} = $new_node;
        $self->{tail} = $new_node;
        $self->{size}++;
        return (1, "Medicamento '$nombre' registrado.");
    }

    # Insertar al inicio
    if ($codigo lt $self->{head}{codigo}) {
        $new_node->{next} = $self->{head};
        $self->{head}{prev} = $new_node;
        $self->{head} = $new_node;
        $self->{size}++;
        return (1, "Medicamento '$nombre' registrado.");
    }

    # Insertar en medio o al final
    my $current = $self->{head};
    while (defined $current->{next} && $current->{next}{codigo} lt $codigo) {
        $current = $current->{next};
    }

    if (!defined $current->{next}) {
        # Al final
        $current->{next} = $new_node;
        $new_node->{prev} = $current;
        $self->{tail} = $new_node;
    } else {
        # En medio
        $new_node->{next}         = $current->{next};
        $new_node->{prev}         = $current;
        $current->{next}{prev}    = $new_node;
        $current->{next}          = $new_node;
    }
    $self->{size}++;
    return (1, "Medicamento '$nombre' registrado.");
}

# --- Buscar por código ---
sub search {
    my ($self, $codigo) = @_;
    my $current = $self->{head};
    while (defined $current) {
        return $current if $current->{codigo} eq $codigo;
        last if $current->{codigo} gt $codigo;
        $current = $current->{next};
    }
    return undef;
}

# --- Eliminar por código ---
sub delete {
    my ($self, $codigo) = @_;
    my $node = $self->search($codigo);
    return (0, "Medicamento '$codigo' no encontrado.") unless defined $node;

    if (defined $node->{prev}) {
        $node->{prev}{next} = $node->{next};
    } else {
        $self->{head} = $node->{next};
    }
    if (defined $node->{next}) {
        $node->{next}{prev} = $node->{prev};
    } else {
        $self->{tail} = $node->{prev};
    }
    $self->{size}--;
    return (1, "Medicamento '$codigo' eliminado.");
}

# --- Obtener todos los nodos como array ---
sub get_all {
    my ($self) = @_;
    my @result;
    my $current = $self->{head};
    while (defined $current) {
        push @result, $current;
        $current = $current->{next};
    }
    return @result;
}

sub is_empty { return $_[0]->{size} == 0; }

# --- Generar DOT para Graphviz ---
sub generate_dot {
    my ($self, $filepath) = @_;
    open(my $fh, '>', $filepath) or die "No se pudo crear $filepath: $!";
    print $fh "digraph MedList {\n";
    print $fh "    graph [bgcolor=\"white\" rankdir=LR fontname=\"Helvetica\"];\n";
    print $fh "    node  [shape=record style=filled fillcolor=\"#d5f5e3\" color=\"#27ae60\" fontcolor=\"#1a5c38\" fontname=\"Helvetica\" fontsize=9];\n";
    print $fh "    edge  [color=\"#52b788\" arrowsize=0.7];\n";
    print $fh "    NULL_HEAD [label=\"HEAD\" shape=plaintext fontcolor=\"#2c3e50\"];\n";
    my $current = $self->{head};
    my $prev_id = "NULL_HEAD";
    while (defined $current) {
        my $id  = "MED_$current->{codigo}";
        my $nom = $current->{nombre};
        my $cod = $current->{codigo};
        my $cant = $current->{cantidad};
        my $nmin = $current->{nivel_minimo};
        $nom =~ s/"/\\"/g;
        my $alert = ($cant <= $nmin) ? " ⚠" : "";
        print $fh "    \"$id\" [label=\"{$cod | $nom | Stock: $cant$alert}\"];\n";
        print $fh "    \"$prev_id\" -> \"$id\";\n";
        print $fh "    \"$id\" -> \"$prev_id\";\n" unless $prev_id eq "NULL_HEAD";
        $prev_id = $id;
        $current = $current->{next};
    }
    print $fh "    \"NULL_TAIL\" [label=\"TAIL\" shape=plaintext fontcolor=\"#2c3e50\"];\n";
    print $fh "    \"$prev_id\" -> \"NULL_TAIL\";\n" unless $prev_id eq "NULL_HEAD";
    print $fh "}\n";
    close($fh);
}

1;