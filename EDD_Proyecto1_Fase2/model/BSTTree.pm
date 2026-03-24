package BSTTree;
use strict;
use utf8;
use warnings;

# ============================================================
# BSTTree.pm - Árbol BST para inventario de equipos médicos
# Clave: código de equipo (prefijo EQU)
# ============================================================

sub new {
    my ($class) = @_;
    return bless { root => undef }, $class;
}

sub _new_node {
    my ($codigo, $nombre, $fabricante, $precio_unitario, $cantidad, $fecha_ingreso, $nivel_minimo) = @_;
    return {
        codigo          => $codigo,
        nombre          => $nombre,
        fabricante      => $fabricante,
        precio_unitario => $precio_unitario + 0,
        cantidad        => $cantidad + 0,
        fecha_ingreso   => $fecha_ingreso,
        nivel_minimo    => $nivel_minimo + 0,
        left            => undef,
        right           => undef,
    };
}

# --- Insertar equipo ---
sub insert {
    my ($self, $codigo, $nombre, $fabricante, $precio, $cantidad, $fecha, $nivel_min) = @_;
    my $exists = $self->search($codigo);
    return (0, "El equipo '$codigo' ya existe en el inventario.") if defined $exists;
    $self->{root} = _insert_rec($self->{root}, $codigo, $nombre, $fabricante, $precio, $cantidad, $fecha, $nivel_min);
    return (1, "Equipo '$nombre' registrado exitosamente.");
}

sub _insert_rec {
    my ($node, $cod, $nom, $fab, $precio, $cant, $fecha, $nmin) = @_;
    unless (defined $node) {
        return _new_node($cod, $nom, $fab, $precio, $cant, $fecha, $nmin);
    }
    if ($cod lt $node->{codigo}) {
        $node->{left} = _insert_rec($node->{left}, $cod, $nom, $fab, $precio, $cant, $fecha, $nmin);
    } elsif ($cod gt $node->{codigo}) {
        $node->{right} = _insert_rec($node->{right}, $cod, $nom, $fab, $precio, $cant, $fecha, $nmin);
    }
    return $node;
}

# --- Buscar equipo ---
sub search {
    my ($self, $codigo) = @_;
    return _search_rec($self->{root}, $codigo);
}

sub _search_rec {
    my ($node, $cod) = @_;
    return undef unless defined $node;
    if ($cod eq $node->{codigo}) {
        return $node;
    } elsif ($cod lt $node->{codigo}) {
        return _search_rec($node->{left}, $cod);
    } else {
        return _search_rec($node->{right}, $cod);
    }
}

# --- Nodo mínimo ---
sub _min_node {
    my ($node) = @_;
    while (defined $node->{left}) { $node = $node->{left}; }
    return $node;
}

# --- Eliminar equipo ---
sub delete {
    my ($self, $codigo) = @_;
    my $exists = $self->search($codigo);
    return (0, "No se encontró el equipo '$codigo'.") unless defined $exists;
    $self->{root} = _delete_rec($self->{root}, $codigo);
    return (1, "Equipo '$codigo' eliminado del inventario.");
}

sub _delete_rec {
    my ($node, $cod) = @_;
    return undef unless defined $node;

    if ($cod lt $node->{codigo}) {
        $node->{left} = _delete_rec($node->{left}, $cod);
    } elsif ($cod gt $node->{codigo}) {
        $node->{right} = _delete_rec($node->{right}, $cod);
    } else {
        if (!defined $node->{left}) { return $node->{right}; }
        if (!defined $node->{right}) { return $node->{left}; }
        my $succ = _min_node($node->{right});
        $node->{codigo}          = $succ->{codigo};
        $node->{nombre}          = $succ->{nombre};
        $node->{fabricante}      = $succ->{fabricante};
        $node->{precio_unitario} = $succ->{precio_unitario};
        $node->{cantidad}        = $succ->{cantidad};
        $node->{fecha_ingreso}   = $succ->{fecha_ingreso};
        $node->{nivel_minimo}    = $succ->{nivel_minimo};
        $node->{right} = _delete_rec($node->{right}, $succ->{codigo});
    }
    return $node;
}

# --- Recorridos ---
sub inorder {
    my ($self) = @_;
    my @r;
    _inorder_rec($self->{root}, \@r);
    return @r;
}
sub _inorder_rec {
    my ($n, $arr) = @_;
    return unless defined $n;
    _inorder_rec($n->{left}, $arr);
    push @$arr, $n;
    _inorder_rec($n->{right}, $arr);
}

sub preorder {
    my ($self) = @_;
    my @r;
    _preorder_rec($self->{root}, \@r);
    return @r;
}
sub _preorder_rec {
    my ($n, $arr) = @_;
    return unless defined $n;
    push @$arr, $n;
    _preorder_rec($n->{left}, $arr);
    _preorder_rec($n->{right}, $arr);
}

sub postorder {
    my ($self) = @_;
    my @r;
    _postorder_rec($self->{root}, \@r);
    return @r;
}
sub _postorder_rec {
    my ($n, $arr) = @_;
    return unless defined $n;
    _postorder_rec($n->{left}, $arr);
    _postorder_rec($n->{right}, $arr);
    push @$arr, $n;
}

sub is_empty { return !defined $_[0]->{root}; }

# --- Generar DOT para Graphviz ---
sub generate_dot {
    my ($self, $filepath) = @_;
    open(my $fh, '>', $filepath) or die "No se pudo crear $filepath: $!";
    print $fh "digraph BST {\n";
    print $fh "    graph [bgcolor=\"white\" fontname=\"Helvetica\"];\n";
    print $fh "    node  [shape=rectangle style=\"filled,rounded\" fillcolor=\"#fdfefe\" color=\"#2c3e50\" fontcolor=\"#2c3e50\" fontname=\"Helvetica\" fontsize=9];\n";
    print $fh "    edge  [color=\"#e94560\" arrowsize=0.7];\n";
    _dot_rec($self->{root}, $fh, 1); # 1 = es raíz
    print $fh "}\n";
    close($fh);
}

sub _dot_rec {
    my ($node, $fh, $is_root) = @_;
    return unless defined $node;
    my $cod  = $node->{codigo};
    my $nom  = $node->{nombre};
    my $fab  = $node->{fabricante};
    my $cant = $node->{cantidad};
    my $nmin = $node->{nivel_minimo};
    $nom =~ s/"/\\"/g;
    $fab =~ s/"/\\"/g;
    my $root_style = $is_root ? " color=\"#27ae60\" penwidth=2" : "";
    print $fh "    \"$cod\" [label=\"$cod\\n$nom\\n$fab\\nStock: $cant (min: $nmin)\"$root_style];\n";
    if (defined $node->{left}) {
        print $fh "    \"$cod\" -> \"$node->{left}{codigo}\" [label=\"L\" color=\"#2980b9\"];\n";
        _dot_rec($node->{left}, $fh, 0);
    } else {
        print $fh "    \"null_L_$cod\" [label=\"NULL\" shape=point style=filled fillcolor=gray];\n";
        print $fh "    \"$cod\" -> \"null_L_$cod\";\n";
    }
    if (defined $node->{right}) {
        print $fh "    \"$cod\" -> \"$node->{right}{codigo}\" [label=\"R\" color=\"#c0392b\"];\n";
        _dot_rec($node->{right}, $fh, 0);
    } else {
        print $fh "    \"null_R_$cod\" [label=\"NULL\" shape=point style=filled fillcolor=gray];\n";
        print $fh "    \"$cod\" -> \"null_R_$cod\";\n";
    }
}

1;