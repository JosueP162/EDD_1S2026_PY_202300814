package SparseMatrix;
use strict;
use utf8;
use warnings;

# ============================================================
# SparseMatrix.pm - Matriz dispersa
# Filas: proveedores | Columnas: fabricantes
# Valor en celda: cantidad total entregada
# Implementada con listas enlazadas (nodos de cabecera + valor)
# ============================================================

sub new {
    my ($class) = @_;
    return bless {
        row_headers => {},  # nit => { nombre, first_cell }
        col_headers => {},  # fabricante => { nombre, first_cell }
    }, $class;
}

# Estructura de celda de valor
sub _new_cell {
    my ($row_key, $col_key, $cantidad) = @_;
    return {
        row_key   => $row_key,
        col_key   => $col_key,
        cantidad  => $cantidad,
        right     => undef,  # siguiente en la misma fila
        down      => undef,  # siguiente en la misma columna
    };
}

# --- Agregar o acumular cantidad ---
sub add {
    my ($self, $proveedor_nit, $proveedor_nombre, $fabricante, $cantidad) = @_;

    # Registrar cabeceras si no existen
    unless (exists $self->{row_headers}{$proveedor_nit}) {
        $self->{row_headers}{$proveedor_nit} = {
            nit        => $proveedor_nit,
            nombre     => $proveedor_nombre,
            first_cell => undef,
        };
    }
    unless (exists $self->{col_headers}{$fabricante}) {
        $self->{col_headers}{$fabricante} = {
            nombre     => $fabricante,
            first_cell => undef,
        };
    }

    # Buscar si ya existe la celda (proveedor, fabricante)
    my $existing = $self->get_cell($proveedor_nit, $fabricante);
    if (defined $existing) {
        $existing->{cantidad} += $cantidad;
        return;
    }

    # Crear nueva celda
    my $cell = _new_cell($proveedor_nit, $fabricante, $cantidad);

    # Insertar en lista de fila
    my $row = $self->{row_headers}{$proveedor_nit};
    if (!defined $row->{first_cell}) {
        $row->{first_cell} = $cell;
    } else {
        my $cur = $row->{first_cell};
        while (defined $cur->{right}) { $cur = $cur->{right}; }
        $cur->{right} = $cell;
    }

    # Insertar en lista de columna
    my $col = $self->{col_headers}{$fabricante};
    if (!defined $col->{first_cell}) {
        $col->{first_cell} = $cell;
    } else {
        my $cur = $col->{first_cell};
        while (defined $cur->{down}) { $cur = $cur->{down}; }
        $cur->{down} = $cell;
    }
}

# --- Obtener celda específica ---
sub get_cell {
    my ($self, $row_key, $col_key) = @_;
    return undef unless exists $self->{row_headers}{$row_key};
    my $cell = $self->{row_headers}{$row_key}{first_cell};
    while (defined $cell) {
        return $cell if $cell->{col_key} eq $col_key;
        $cell = $cell->{right};
    }
    return undef;
}

# --- Obtener todas las filas de un proveedor ---
sub get_row {
    my ($self, $row_key) = @_;
    my @cells;
    return @cells unless exists $self->{row_headers}{$row_key};
    my $cell = $self->{row_headers}{$row_key}{first_cell};
    while (defined $cell) {
        push @cells, $cell;
        $cell = $cell->{right};
    }
    return @cells;
}

# --- Obtener lista de proveedores ---
sub get_row_keys { return keys %{$_[0]->{row_headers}}; }

# --- Obtener lista de fabricantes ---
sub get_col_keys { return keys %{$_[0]->{col_headers}}; }

sub is_empty { return scalar(keys %{$_[0]->{row_headers}}) == 0; }

# --- Generar DOT para Graphviz ---
sub generate_dot {
    my ($self, $filepath) = @_;
    open(my $fh, '>', $filepath) or die "No se pudo crear $filepath: $!";
    print $fh "digraph SparseMatrix {\n";
    print $fh "    graph [bgcolor=\"white\" fontname=\"Helvetica\" rankdir=LR];\n";
    print $fh "    node  [fontname=\"Helvetica\" fontsize=9 fontcolor=\"#2c3e50\"];\n";
    print $fh "    edge  [fontsize=8];\n";

    # Cabeceras de fila (proveedores)
    print $fh "    subgraph cluster_rows {\n";
    print $fh "        label=\"Proveedores\" fontcolor=\"#2c3e50\" color=none;\n";
    foreach my $nit (sort keys %{$self->{row_headers}}) {
        my $rh  = $self->{row_headers}{$nit};
        my $id  = "ROW_$nit"; $id =~ s/[-]/_/g;
        my $nom = $rh->{nombre}; $nom =~ s/"/\\"/g;
        print $fh "        \"$id\" [label=\"$nom\\n($nit)\" shape=rectangle style=filled fillcolor=\"#d6eaf8\" color=\"#2980b9\"];\n";
    }
    print $fh "    }\n";

    # Cabeceras de columna (fabricantes)
    print $fh "    subgraph cluster_cols {\n";
    print $fh "        label=\"Fabricantes\" fontcolor=\"#2c3e50\" color=none;\n";
    foreach my $fab (sort keys %{$self->{col_headers}}) {
        my $id  = "COL_$fab"; $id =~ s/[\s\-\/]/_/g;
        print $fh "        \"$id\" [label=\"$fab\" shape=rectangle style=filled fillcolor=\"#d5f5e3\" color=\"#27ae60\"];\n";
    }
    print $fh "    }\n";

    # Nodos de valor y conexiones
    foreach my $nit (sort keys %{$self->{row_headers}}) {
        my $row_id = "ROW_$nit"; $row_id =~ s/[-]/_/g;
        my $cell = $self->{row_headers}{$nit}{first_cell};
        while (defined $cell) {
            my $fab    = $cell->{col_key};
            my $col_id = "COL_$fab"; $col_id =~ s/[\s\-\/]/_/g;
            my $val_id = "VAL_${nit}_${fab}"; $val_id =~ s/[\s\-\/]/_/g;
            print $fh "    \"$val_id\" [label=\"$cell->{cantidad}\" shape=circle style=filled fillcolor=\"#fef9e7\" color=\"#e67e22\" fixedsize=true width=0.7];\n";
            print $fh "    \"$row_id\" -> \"$val_id\" [color=\"#e9c46a\" arrowsize=0.6];\n";
            print $fh "    \"$val_id\" -> \"$col_id\" [color=\"#a8dadc\" arrowsize=0.6];\n";
            $cell = $cell->{right};
        }
    }
    print $fh "}\n";
    close($fh);
}

1;