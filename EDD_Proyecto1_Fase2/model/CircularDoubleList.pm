package CircularDoubleList;
use strict;
use utf8;
use warnings;

# ============================================================
# CircularDoubleList.pm - Lista circular doblemente enlazada
# Para proveedores del hospital
# ============================================================

sub new {
    my ($class) = @_;
    return bless { head => undef, size => 0 }, $class;
}

sub _new_node {
    my ($nit, $nombre, $telefono, $direccion) = @_;
    return {
        nit       => $nit,
        nombre    => $nombre,
        telefono  => $telefono,
        direccion => $direccion,
        entregas  => [],  # historial de entregas
        prev      => undef,
        next      => undef,
    };
}

# --- Buscar proveedor por NIT ---
sub search {
    my ($self, $nit) = @_;
    return undef unless defined $self->{head};
    my $current = $self->{head};
    do {
        return $current if $current->{nit} eq $nit;
        $current = $current->{next};
    } while ($current != $self->{head});
    return undef;
}

# --- Insertar o actualizar proveedor ---
sub insert_or_update {
    my ($self, $nit, $nombre, $telefono, $direccion, $entrega_ref) = @_;
    my $existing = $self->search($nit);
    if (defined $existing) {
        push @{$existing->{entregas}}, $entrega_ref if defined $entrega_ref;
        return (1, "Entrega registrada para proveedor '$nombre'.");
    }
    my $new_node = _new_node($nit, $nombre, $telefono, $direccion);
    push @{$new_node->{entregas}}, $entrega_ref if defined $entrega_ref;

    if (!defined $self->{head}) {
        $self->{head}       = $new_node;
        $new_node->{next}   = $new_node;
        $new_node->{prev}   = $new_node;
    } else {
        my $tail = $self->{head}{prev};
        $tail->{next}          = $new_node;
        $new_node->{prev}      = $tail;
        $new_node->{next}      = $self->{head};
        $self->{head}{prev}    = $new_node;
    }
    $self->{size}++;
    return (1, "Proveedor '$nombre' registrado.");
}

# --- Obtener todos ---
sub get_all {
    my ($self) = @_;
    return () unless defined $self->{head};
    my @result;
    my $current = $self->{head};
    do {
        push @result, $current;
        $current = $current->{next};
    } while ($current != $self->{head});
    return @result;
}

sub is_empty { return $_[0]->{size} == 0; }

# --- Generar DOT para Graphviz ---
sub generate_dot {
    my ($self, $filepath) = @_;
    open(my $fh, '>', $filepath) or die "No se pudo crear $filepath: $!";
    print $fh "digraph ProvList {\n";
    print $fh "    graph [bgcolor=\"white\" rankdir=LR fontname=\"Helvetica\"];\n";
    print $fh "    node  [shape=record style=filled fillcolor=\"#e8daef\" color=\"#8e44ad\" fontcolor=\"#4a235a\" fontname=\"Helvetica\" fontsize=9];\n";
    print $fh "    edge  [color=\"#7209b7\" arrowsize=0.6];\n";
    return unless defined $self->{head};
    my @nodes;
    my $current = $self->{head};
    do {
        push @nodes, $current;
        $current = $current->{next};
    } while ($current != $self->{head});

    foreach my $n (@nodes) {
        my $id   = "PROV_$n->{nit}";
        $id =~ s/[-]/_/g;
        my $nom  = $n->{nombre}; $nom =~ s/"/\\"/g;
        my $ent  = scalar @{$n->{entregas}};
        print $fh "    \"$id\" [label=\"{$n->{nit} | $nom | Entregas: $ent}\"];\n";
    }
    for my $i (0..$#nodes) {
        my $curr_id = "PROV_$nodes[$i]{nit}"; $curr_id =~ s/[-]/_/g;
        my $next_id = "PROV_$nodes[($i+1) % scalar @nodes]{nit}"; $next_id =~ s/[-]/_/g;
        my $prev_id = "PROV_$nodes[($i-1+scalar @nodes) % scalar @nodes]{nit}"; $prev_id =~ s/[-]/_/g;
        print $fh "    \"$curr_id\" -> \"$next_id\" [label=\"next\" color=\"#c0392b\"];\n";
        print $fh "    \"$curr_id\" -> \"$prev_id\" [label=\"prev\" color=\"#2980b9\" style=dashed];\n";
    }
    print $fh "}\n";
    close($fh);
}

1;