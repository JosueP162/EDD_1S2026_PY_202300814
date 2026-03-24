package AVLTree;
use strict;
use utf8;
use warnings;

# ============================================================
# AVLTree.pm - Árbol AVL para personal médico autorizado
# Ordenado por número de colegio profesional
# ============================================================

# --- Constructor del árbol ---
sub new {
    my ($class) = @_;
    return bless { root => undef }, $class;
}

# --- Constructor de nodo ---
sub _new_node {
    my ($numero_colegio, $nombre_completo, $tipo_usuario, $departamento, $especialidad, $contrasena) = @_;
    return {
        numero_colegio  => $numero_colegio,
        nombre_completo => $nombre_completo,
        tipo_usuario    => $tipo_usuario,
        departamento    => $departamento,
        especialidad    => $especialidad // '',
        contrasena      => $contrasena,
        height          => 1,
        left            => undef,
        right           => undef,
    };
}

# --- Altura de un nodo ---
sub _height {
    my ($node) = @_;
    return 0 unless defined $node;
    return $node->{height};
}

# --- Factor de balance ---
sub _balance_factor {
    my ($node) = @_;
    return 0 unless defined $node;
    return _height($node->{left}) - _height($node->{right});
}

# --- Actualizar altura ---
sub _update_height {
    my ($node) = @_;
    return unless defined $node;
    my $lh = _height($node->{left});
    my $rh = _height($node->{right});
    $node->{height} = 1 + ($lh > $rh ? $lh : $rh);
}

# --- Rotación derecha ---
sub _rotate_right {
    my ($y) = @_;
    my $x  = $y->{left};
    my $t2 = $x->{right};
    $x->{right} = $y;
    $y->{left}  = $t2;
    _update_height($y);
    _update_height($x);
    return $x;
}

# --- Rotación izquierda ---
sub _rotate_left {
    my ($x) = @_;
    my $y  = $x->{right};
    my $t2 = $y->{left};
    $y->{left}  = $x;
    $x->{right} = $t2;
    _update_height($x);
    _update_height($y);
    return $y;
}

# --- Balancear nodo ---
sub _balance {
    my ($node) = @_;
    return $node unless defined $node;
    _update_height($node);
    my $bf = _balance_factor($node);

    # Caso Left-Left
    if ($bf > 1 && _balance_factor($node->{left}) >= 0) {
        return _rotate_right($node);
    }
    # Caso Left-Right
    if ($bf > 1 && _balance_factor($node->{left}) < 0) {
        $node->{left} = _rotate_left($node->{left});
        return _rotate_right($node);
    }
    # Caso Right-Right
    if ($bf < -1 && _balance_factor($node->{right}) <= 0) {
        return _rotate_left($node);
    }
    # Caso Right-Left
    if ($bf < -1 && _balance_factor($node->{right}) > 0) {
        $node->{right} = _rotate_right($node->{right});
        return _rotate_left($node);
    }
    return $node;
}

# --- Insertar usuario ---
sub insert {
    my ($self, $numero_colegio, $nombre_completo, $tipo_usuario, $departamento, $especialidad, $contrasena) = @_;
    my $exists = $self->search($numero_colegio);
    return (0, "El número de colegio '$numero_colegio' ya está registrado.") if defined $exists;
    $self->{root} = _insert_rec($self->{root}, $numero_colegio, $nombre_completo, $tipo_usuario, $departamento, $especialidad, $contrasena);
    return (1, "Usuario '$nombre_completo' registrado exitosamente.");
}

sub _insert_rec {
    my ($node, $nc, $nombre, $tipo, $dep, $esp, $pass) = @_;
    unless (defined $node) {
        return _new_node($nc, $nombre, $tipo, $dep, $esp, $pass);
    }
    if ($nc lt $node->{numero_colegio}) {
        $node->{left} = _insert_rec($node->{left}, $nc, $nombre, $tipo, $dep, $esp, $pass);
    } elsif ($nc gt $node->{numero_colegio}) {
        $node->{right} = _insert_rec($node->{right}, $nc, $nombre, $tipo, $dep, $esp, $pass);
    } else {
        return $node; # duplicado
    }
    return _balance($node);
}

# --- Buscar usuario por número de colegio ---
sub search {
    my ($self, $numero_colegio) = @_;
    return _search_rec($self->{root}, $numero_colegio);
}

sub _search_rec {
    my ($node, $nc) = @_;
    return undef unless defined $node;
    if ($nc eq $node->{numero_colegio}) {
        return $node;
    } elsif ($nc lt $node->{numero_colegio}) {
        return _search_rec($node->{left}, $nc);
    } else {
        return _search_rec($node->{right}, $nc);
    }
}

# --- Nodo mínimo (para eliminación) ---
sub _min_node {
    my ($node) = @_;
    while (defined $node->{left}) {
        $node = $node->{left};
    }
    return $node;
}

# --- Eliminar usuario ---
sub delete {
    my ($self, $numero_colegio) = @_;
    my $exists = $self->search($numero_colegio);
    return (0, "No se encontró el colegio '$numero_colegio'.") unless defined $exists;
    $self->{root} = _delete_rec($self->{root}, $numero_colegio);
    return (1, "Usuario con colegio '$numero_colegio' eliminado.");
}

sub _delete_rec {
    my ($node, $nc) = @_;
    return undef unless defined $node;

    if ($nc lt $node->{numero_colegio}) {
        $node->{left} = _delete_rec($node->{left}, $nc);
    } elsif ($nc gt $node->{numero_colegio}) {
        $node->{right} = _delete_rec($node->{right}, $nc);
    } else {
        # Nodo encontrado
        if (!defined $node->{left} || !defined $node->{right}) {
            $node = defined $node->{left} ? $node->{left} : $node->{right};
        } else {
            my $successor = _min_node($node->{right});
            $node->{numero_colegio}  = $successor->{numero_colegio};
            $node->{nombre_completo} = $successor->{nombre_completo};
            $node->{tipo_usuario}    = $successor->{tipo_usuario};
            $node->{departamento}    = $successor->{departamento};
            $node->{especialidad}    = $successor->{especialidad};
            $node->{contrasena}      = $successor->{contrasena};
            $node->{right} = _delete_rec($node->{right}, $successor->{numero_colegio});
        }
    }
    return undef unless defined $node;
    return _balance($node);
}

# --- Actualizar nombre o contraseña ---
sub update_user {
    my ($self, $numero_colegio, $nuevo_nombre, $nueva_contrasena) = @_;
    my $node = $self->search($numero_colegio);
    return (0, "Usuario no encontrado.") unless defined $node;
    $node->{nombre_completo} = $nuevo_nombre     if defined $nuevo_nombre && $nuevo_nombre ne '';
    $node->{contrasena}      = $nueva_contrasena if defined $nueva_contrasena && $nueva_contrasena ne '';
    return (1, "Usuario actualizado.");
}

# --- Recorridos ---
sub inorder {
    my ($self) = @_;
    my @result;
    _inorder_rec($self->{root}, \@result);
    return @result;
}
sub _inorder_rec {
    my ($node, $arr) = @_;
    return unless defined $node;
    _inorder_rec($node->{left}, $arr);
    push @$arr, $node;
    _inorder_rec($node->{right}, $arr);
}

sub preorder {
    my ($self) = @_;
    my @result;
    _preorder_rec($self->{root}, \@result);
    return @result;
}
sub _preorder_rec {
    my ($node, $arr) = @_;
    return unless defined $node;
    push @$arr, $node;
    _preorder_rec($node->{left}, $arr);
    _preorder_rec($node->{right}, $arr);
}

sub postorder {
    my ($self) = @_;
    my @result;
    _postorder_rec($self->{root}, \@result);
    return @result;
}
sub _postorder_rec {
    my ($node, $arr) = @_;
    return unless defined $node;
    _postorder_rec($node->{left}, $arr);
    _postorder_rec($node->{right}, $arr);
    push @$arr, $node;
}

# --- Verificar si el árbol está vacío ---
sub is_empty {
    my ($self) = @_;
    return !defined $self->{root};
}

# --- Generar reporte Graphviz ---
sub generate_dot {
    my ($self, $filepath) = @_;
    open(my $fh, '>', $filepath) or die "No se pudo crear $filepath: $!";
    print $fh "digraph AVL {\n";
    print $fh "    graph [bgcolor=\"white\" fontname=\"Helvetica\"];\n";
    print $fh "    node  [shape=circle style=filled fillcolor=\"#d6eaf8\" color=\"#2980b9\" fontcolor=\"#1a1a2e\" fontname=\"Helvetica\" fontsize=10];\n";
    print $fh "    edge  [color=\"#2980b9\" arrowsize=0.7];\n";
    _dot_rec($self->{root}, $fh);
    print $fh "}\n";
    close($fh);
}

sub _dot_rec {
    my ($node, $fh) = @_;
    return unless defined $node;
    my $nc   = $node->{numero_colegio};
    my $name = $node->{nombre_completo};
    my $tipo = $node->{tipo_usuario};
    my $dep  = $node->{departamento};
    # Escapar caracteres especiales
    $name =~ s/"/\\"/g;
    print $fh "    \"$nc\" [label=\"$nc\\n$name\\n$tipo | $dep\"];\n";
    if (defined $node->{left}) {
        print $fh "    \"$nc\" -> \"$node->{left}{numero_colegio}\" [label=\"L\"];\n";
        _dot_rec($node->{left}, $fh);
    }
    if (defined $node->{right}) {
        print $fh "    \"$nc\" -> \"$node->{right}{numero_colegio}\" [label=\"R\"];\n";
        _dot_rec($node->{right}, $fh);
    }
}

1;