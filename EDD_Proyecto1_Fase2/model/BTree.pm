package BTree;
use strict;
use utf8;
use warnings;

# ============================================================
# BTree.pm - Árbol B de Orden 4 para suministros médicos
# Orden 4: max 3 claves por nodo, max 4 hijos
# ============================================================

use constant ORDER => 4;  # orden del árbol
use constant MAX_KEYS => ORDER - 1;       # 3 claves máx
use constant MIN_KEYS => int(ORDER / 2) - 1; # 1 clave mín (excepto raíz)

sub new {
    my ($class) = @_;
    return bless { root => undef }, $class;
}

sub _new_node {
    return {
        keys     => [],   # lista de hashrefs con datos del suministro
        children => [],   # hijos
        is_leaf  => 1,
    };
}

# Clave de ordenamiento: campo 'codigo' del suministro
sub _key { return $_[0]->{codigo}; }

# --- Buscar suministro ---
sub search {
    my ($self, $codigo) = @_;
    return _search_rec($self->{root}, $codigo);
}

sub _search_rec {
    my ($node, $cod) = @_;
    return undef unless defined $node;
    my @keys = @{$node->{keys}};
    my $i = 0;
    while ($i < scalar @keys && $cod gt _key($keys[$i])) { $i++; }
    if ($i < scalar @keys && $cod eq _key($keys[$i])) {
        return $keys[$i];
    }
    return undef if $node->{is_leaf};
    return _search_rec($node->{children}[$i], $cod);
}

# --- Insertar suministro ---
sub insert {
    my ($self, $codigo, $nombre, $fabricante, $precio, $cantidad, $fecha_venc, $nivel_minimo) = @_;
    my $exists = $self->search($codigo);
    return (0, "El suministro '$codigo' ya existe.") if defined $exists;

    my $item = {
        codigo        => $codigo,
        nombre        => $nombre,
        fabricante    => $fabricante,
        precio        => $precio + 0,
        cantidad      => $cantidad + 0,
        fecha_venc    => $fecha_venc // 'N/A',
        nivel_minimo  => $nivel_minimo + 0,
    };

    if (!defined $self->{root}) {
        $self->{root} = _new_node();
        push @{$self->{root}{keys}}, $item;
        return (1, "Suministro '$nombre' registrado.");
    }

    # Si la raíz está llena, crear nueva raíz
    if (scalar @{$self->{root}{keys}} == MAX_KEYS) {
        my $new_root = _new_node();
        $new_root->{is_leaf} = 0;
        push @{$new_root->{children}}, $self->{root};
        _split_child($new_root, 0);
        $self->{root} = $new_root;
    }
    _insert_non_full($self->{root}, $item);
    return (1, "Suministro '$nombre' registrado.");
}

sub _insert_non_full {
    my ($node, $item) = @_;
    my $i = scalar(@{$node->{keys}}) - 1;

    if ($node->{is_leaf}) {
        push @{$node->{keys}}, undef; # placeholder
        while ($i >= 0 && $item->{codigo} lt _key($node->{keys}[$i])) {
            $node->{keys}[$i + 1] = $node->{keys}[$i];
            $i--;
        }
        $node->{keys}[$i + 1] = $item;
    } else {
        while ($i >= 0 && $item->{codigo} lt _key($node->{keys}[$i])) { $i--; }
        $i++;
        if (scalar(@{$node->{children}[$i]{keys}}) == MAX_KEYS) {
            _split_child($node, $i);
            if ($item->{codigo} gt _key($node->{keys}[$i])) { $i++; }
        }
        _insert_non_full($node->{children}[$i], $item);
    }
}

sub _split_child {
    my ($parent, $i) = @_;
    my $full_child = $parent->{children}[$i];
    my $new_child  = _new_node();
    $new_child->{is_leaf} = $full_child->{is_leaf};

    my $mid = int(MAX_KEYS / 2); # índice del elemento medio (1 para orden 4)

    # El nuevo hijo obtiene las claves después del medio
    @{$new_child->{keys}} = splice(@{$full_child->{keys}}, $mid + 1);

    # Si no es hoja, mover los hijos también
    unless ($full_child->{is_leaf}) {
        @{$new_child->{children}} = splice(@{$full_child->{children}}, $mid + 1);
    }

    # La clave del medio sube al padre
    my $median_key = $full_child->{keys}[$mid];
    $full_child->{keys} = [@{$full_child->{keys}}[0..$mid-1]];

    # Insertar la clave media en el padre
    splice(@{$parent->{keys}}, $i, 0, $median_key);
    splice(@{$parent->{children}}, $i + 1, 0, $new_child);
}

# --- Eliminar suministro ---
sub delete {
    my ($self, $codigo) = @_;
    return (0, "El árbol está vacío.") unless defined $self->{root};
    my $exists = $self->search($codigo);
    return (0, "Suministro '$codigo' no encontrado.") unless defined $exists;
    _delete_rec($self->{root}, $codigo);
    # Si la raíz quedó vacía, actualizar
    if (scalar(@{$self->{root}{keys}}) == 0 && !$self->{root}{is_leaf}) {
        $self->{root} = $self->{root}{children}[0];
    }
    return (1, "Suministro '$codigo' eliminado.");
}

sub _delete_rec {
    my ($node, $cod) = @_;
    my $i = 0;
    my @keys = @{$node->{keys}};
    while ($i < scalar @keys && $cod gt _key($keys[$i])) { $i++; }

    if ($i < scalar @keys && $cod eq _key($node->{keys}[$i])) {
        # Encontrado en este nodo
        if ($node->{is_leaf}) {
            splice(@{$node->{keys}}, $i, 1);
        } else {
            _delete_internal($node, $i, $cod);
        }
    } else {
        return if $node->{is_leaf};
        my $last = ($i == scalar @{$node->{keys}});
        _fill_child($node, $i) if scalar(@{$node->{children}[$i]{keys}}) <= MIN_KEYS;
        if ($last && $i > scalar @{$node->{keys}}) {
            _delete_rec($node->{children}[$i - 1], $cod);
        } else {
            _delete_rec($node->{children}[$i], $cod);
        }
    }
}

sub _delete_internal {
    my ($node, $i, $cod) = @_;
    if (scalar(@{$node->{children}[$i]{keys}}) > MIN_KEYS) {
        my $pred = _get_predecessor($node->{children}[$i]);
        $node->{keys}[$i] = $pred;
        _delete_rec($node->{children}[$i], _key($pred));
    } elsif (scalar(@{$node->{children}[$i+1]{keys}}) > MIN_KEYS) {
        my $succ = _get_successor($node->{children}[$i+1]);
        $node->{keys}[$i] = $succ;
        _delete_rec($node->{children}[$i+1], _key($succ));
    } else {
        _merge($node, $i);
        _delete_rec($node->{children}[$i], $cod);
    }
}

sub _get_predecessor {
    my ($node) = @_;
    while (!$node->{is_leaf}) { $node = $node->{children}[-1]; }
    return $node->{keys}[-1];
}

sub _get_successor {
    my ($node) = @_;
    while (!$node->{is_leaf}) { $node = $node->{children}[0]; }
    return $node->{keys}[0];
}

sub _fill_child {
    my ($node, $i) = @_;
    if ($i > 0 && scalar(@{$node->{children}[$i-1]{keys}}) > MIN_KEYS) {
        _borrow_from_prev($node, $i);
    } elsif ($i < scalar(@{$node->{keys}}) && scalar(@{$node->{children}[$i+1]{keys}}) > MIN_KEYS) {
        _borrow_from_next($node, $i);
    } else {
        if ($i < scalar @{$node->{keys}}) {
            _merge($node, $i);
        } else {
            _merge($node, $i - 1);
        }
    }
}

sub _borrow_from_prev {
    my ($node, $i) = @_;
    my $child  = $node->{children}[$i];
    my $sibling = $node->{children}[$i-1];
    unshift @{$child->{keys}}, $node->{keys}[$i-1];
    $node->{keys}[$i-1] = pop @{$sibling->{keys}};
    unless ($child->{is_leaf}) {
        unshift @{$child->{children}}, pop @{$sibling->{children}};
    }
}

sub _borrow_from_next {
    my ($node, $i) = @_;
    my $child   = $node->{children}[$i];
    my $sibling = $node->{children}[$i+1];
    push @{$child->{keys}}, $node->{keys}[$i];
    $node->{keys}[$i] = shift @{$sibling->{keys}};
    unless ($child->{is_leaf}) {
        push @{$child->{children}}, shift @{$sibling->{children}};
    }
}

sub _merge {
    my ($node, $i) = @_;
    my $child   = $node->{children}[$i];
    my $sibling = $node->{children}[$i+1];
    push @{$child->{keys}}, $node->{keys}[$i];
    push @{$child->{keys}}, @{$sibling->{keys}};
    unless ($child->{is_leaf}) {
        push @{$child->{children}}, @{$sibling->{children}};
    }
    splice(@{$node->{keys}}, $i, 1);
    splice(@{$node->{children}}, $i+1, 1);
}

# --- Recorrido In-Orden ---
sub inorder {
    my ($self) = @_;
    my @result;
    _inorder_rec($self->{root}, \@result);
    return @result;
}
sub _inorder_rec {
    my ($node, $arr) = @_;
    return unless defined $node;
    my $n = scalar @{$node->{keys}};
    for my $i (0..$n-1) {
        _inorder_rec($node->{children}[$i], $arr) unless $node->{is_leaf};
        push @$arr, $node->{keys}[$i];
    }
    _inorder_rec($node->{children}[$n], $arr) unless $node->{is_leaf};
}

sub is_empty { return !defined $_[0]->{root}; }

# --- Generar DOT para Graphviz ---
sub generate_dot {
    my ($self, $filepath) = @_;
    open(my $fh, '>', $filepath) or die "No se pudo crear $filepath: $!";
    print $fh "digraph BTree {\n";
    print $fh "    graph [bgcolor=\"white\" fontname=\"Helvetica\" rankdir=TB];\n";
    print $fh "    node  [shape=record style=filled fontcolor=\"#2c3e50\" fontname=\"Helvetica\" fontsize=9];\n";
    print $fh "    edge  [color=\"#7f8c8d\" arrowsize=0.7];\n";
    my $counter = [0];
    _dot_node($self->{root}, $fh, $counter) if defined $self->{root};
    print $fh "}\n";
    close($fh);
}

sub _dot_node {
    my ($node, $fh, $counter) = @_;
    return unless defined $node;
    my $id = "node" . $counter->[0]++;
    $node->{_dot_id} = $id;

    my $n = scalar @{$node->{keys}};
    my $cap = MAX_KEYS;
    # Color: amarillo si lleno (3 claves), verde si tiene espacio
    my $color = ($n == $cap) ? '"#f9e79f"' : '"#a9dfbf"';
    my $label = "{";
    for my $i (0..$n-1) {
        $label .= "<c$i> |" unless $node->{is_leaf};
        $label .= "<k$i> $node->{keys}[$i]{codigo}\\n$node->{keys}[$i]{nombre}";
        $label .= "|" if $i < $n-1;
    }
    $label .= "|<c$n> " unless $node->{is_leaf};
    $label .= "}";

    print $fh "    $id [label=\"$label\" fillcolor=$color];\n";

    unless ($node->{is_leaf}) {
        for my $i (0..$n) {
            if (defined $node->{children}[$i]) {
                _dot_node($node->{children}[$i], $fh, $counter);
                my $child_id = $node->{children}[$i]{_dot_id};
                print $fh "    ${id}:c$i -> ${child_id};\n";
            }
        }
    }
}

1;