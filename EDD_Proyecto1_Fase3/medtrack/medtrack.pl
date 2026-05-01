#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Encode qw(encode decode);
use Gtk3 -init;
use JSON;
use Digest::SHA qw(sha256_hex);
use POSIX qw(strftime);
use File::Path qw(make_path);
use Cwd qw(abs_path);

binmode(STDOUT, ':utf8');
binmode(STDERR, ':utf8');

# ============================================================
# CONSTANTES DEL SISTEMA
# ============================================================
my $BASE_DIR    = abs_path(".");
my $DATA_DIR    = "$BASE_DIR/data";
my $CHATS_DIR   = "$BASE_DIR/chats";
my $REPORTS_DIR = "$BASE_DIR/reportes";

make_path($DATA_DIR, $CHATS_DIR, $REPORTS_DIR) unless -d $DATA_DIR;

my %DEPT_COLORS = (
    'DEP-ADM' => '#E74C3C',
    'DEP-MED' => '#3498DB',
    'DEP-CIR' => '#2ECC71',
    'DEP-LAB' => '#F39C12',
    'DEP-FAR' => '#9B59B6',
    'SIN-DEP' => '#95A5A6',
);

my %DEPT_NAMES = (
    'DEP-ADM' => 'Administración General',
    'DEP-MED' => 'Medicina General',
    'DEP-CIR' => 'Cirugía y Quirófanos',
    'DEP-LAB' => 'Laboratorio Clínico',
    'DEP-FAR' => 'Farmacia Hospitalaria',
    'SIN-DEP' => 'Sin Departamento',
);

my %TIPO_NAMES = (
    'TIPO-01' => 'Médico General',
    'TIPO-02' => 'Médico Especialista/Cirujano',
    'TIPO-03' => 'Enfermero/a',
    'TIPO-04' => 'Técnico de Laboratorio',
    'TIPO-05' => 'Personal Administrativo',
);

# ============================================================
# ESTRUCTURAS DE DATOS GLOBALES
# ============================================================

# --- Árbol AVL (usuarios por número de colegio) ---
my %avl_tree = ();   # clave=no_colegio, valor=nodo

# --- Tabla Hash (agrupa por TIPO-01..04) ---
# Implementación manual con chaining (listas enlazadas por bucket)
my @hash_table = ();  # array de 4 buckets (TIPO-01..04)
my $HASH_SIZE = 4;
for my $i (0..$HASH_SIZE-1) { $hash_table[$i] = []; }

# --- Grafo No Dirigido (lista de adyacencia) ---
my %grafo = ();       # clave=no_colegio, valor=hash de vecinos

# --- Solicitudes pendientes del grafo ---
my %solicitudes_grafo = ();  # clave="solicitante|receptor", valor=estado

# --- Lista Circular Doblemente Enlazada (solicitudes de reabastecimiento) ---
my $lista_circular_head = undef;
my $lista_circular_size = 0;

# --- Inventario (3 estructuras distintas) ---
# Lista Doblemente Enlazada -> medicamentos
my $med_list_head = undef;
my $med_list_tail = undef;

# BST -> equipos
my $bst_root = undef;

# Árbol B Orden 4 -> suministros
my $btree_root = undef;

# --- Árbol de Merkle (integridad de solicitudes) ---
my @merkle_leaves = ();

# --- Chats en memoria ---
my %chats_memory = ();  # clave="col_a|col_b", valor=[mensajes]

# --- Usuario actual en sesión ---
my $current_user   = undef;
my $current_is_admin = 0;

# ============================================================
# ÁRBOL AVL - IMPLEMENTACIÓN MANUAL
# ============================================================
sub avl_height {
    my ($node) = @_;
    return 0 unless defined $node;
    return $node->{height};
}

sub avl_balance_factor {
    my ($node) = @_;
    return 0 unless defined $node;
    return avl_height($node->{left}) - avl_height($node->{right});
}

sub avl_update_height {
    my ($node) = @_;
    return unless defined $node;
    my $lh = avl_height($node->{left});
    my $rh = avl_height($node->{right});
    $node->{height} = ($lh > $rh ? $lh : $rh) + 1;
}

sub avl_rotate_right {
    my ($y) = @_;
    my $x  = $y->{left};
    my $t2 = $x->{right};
    $x->{right} = $y;
    $y->{left}  = $t2;
    avl_update_height($y);
    avl_update_height($x);
    return $x;
}

sub avl_rotate_left {
    my ($x) = @_;
    my $y  = $x->{right};
    my $t2 = $y->{left};
    $y->{left}  = $x;
    $x->{right} = $t2;
    avl_update_height($x);
    avl_update_height($y);
    return $y;
}

sub avl_insert {
    my ($node, $user) = @_;
    my $key = $user->{numero_colegio};

    unless (defined $node) {
        return {
            key    => $key,
            data   => $user,
            left   => undef,
            right  => undef,
            height => 1,
        };
    }

    if ($key lt $node->{key}) {
        $node->{left} = avl_insert($node->{left}, $user);
    } elsif ($key gt $node->{key}) {
        $node->{right} = avl_insert($node->{right}, $user);
    } else {
        $node->{data} = $user;  # actualizar
        return $node;
    }

    avl_update_height($node);
    my $bf = avl_balance_factor($node);

    # LL
    if ($bf > 1 && $key lt $node->{left}{key}) {
        return avl_rotate_right($node);
    }
    # RR
    if ($bf < -1 && $key gt $node->{right}{key}) {
        return avl_rotate_left($node);
    }
    # LR
    if ($bf > 1 && $key gt $node->{left}{key}) {
        $node->{left} = avl_rotate_left($node->{left});
        return avl_rotate_right($node);
    }
    # RL
    if ($bf < -1 && $key lt $node->{right}{key}) {
        $node->{right} = avl_rotate_right($node->{right});
        return avl_rotate_left($node);
    }
    return $node;
}

sub avl_search {
    my ($node, $key) = @_;
    return undef unless defined $node;
    return $node->{data} if $key eq $node->{key};
    if ($key lt $node->{key}) { return avl_search($node->{left}, $key); }
    else                       { return avl_search($node->{right}, $key); }
}

sub avl_inorder {
    my ($node, $result) = @_;
    return unless defined $node;
    avl_inorder($node->{left}, $result);
    push @$result, $node->{data};
    avl_inorder($node->{right}, $result);
}

# Variable global del AVL root
my $avl_root = undef;

# ============================================================
# TABLA HASH - IMPLEMENTACIÓN MANUAL (chaining)
# ============================================================
sub hash_function {
    my ($tipo) = @_;
    # TIPO-01 => 0, TIPO-02 => 1, TIPO-03 => 2, TIPO-04 => 3
    if ($tipo =~ /TIPO-0(\d)/) {
        my $idx = $1 - 1;
        return $idx if $idx >= 0 && $idx < $HASH_SIZE;
    }
    return -1;  # TIPO-05 (admin) no va en la tabla
}

sub hash_insert {
    my ($user) = @_;
    my $idx = hash_function($user->{tipo_usuario});
    return if $idx < 0;
    # Verificar si ya existe (actualizar)
    for my $entry (@{$hash_table[$idx]}) {
        if ($entry->{numero_colegio} eq $user->{numero_colegio}) {
            %$entry = %$user;
            return;
        }
    }
    push @{$hash_table[$idx]}, {%$user};
}

sub hash_remove {
    my ($numero_colegio, $tipo) = @_;
    my $idx = hash_function($tipo);
    return if $idx < 0;
    @{$hash_table[$idx]} = grep { $_->{numero_colegio} ne $numero_colegio } @{$hash_table[$idx]};
}

sub hash_get_by_tipo {
    my ($tipo) = @_;
    my $idx = hash_function($tipo);
    return [] if $idx < 0;
    return $hash_table[$idx];
}

# ============================================================
# GRAFO NO DIRIGIDO - LISTA DE ADYACENCIA
# ============================================================
sub grafo_add_node {
    my ($col) = @_;
    $grafo{$col} = {} unless exists $grafo{$col};
}

sub grafo_add_edge {
    my ($col_a, $col_b) = @_;
    grafo_add_node($col_a);
    grafo_add_node($col_b);
    $grafo{$col_a}{$col_b} = 1;
    $grafo{$col_b}{$col_a} = 1;
}

sub grafo_remove_edge {
    my ($col_a, $col_b) = @_;
    delete $grafo{$col_a}{$col_b} if exists $grafo{$col_a};
    delete $grafo{$col_b}{$col_a} if exists $grafo{$col_b};
}

sub grafo_neighbors {
    my ($col) = @_;
    return () unless exists $grafo{$col};
    return keys %{$grafo{$col}};
}

sub grafo_are_connected {
    my ($col_a, $col_b) = @_;
    return 0 unless exists $grafo{$col_a};
    return exists $grafo{$col_a}{$col_b} ? 1 : 0;
}

# BFS 2 saltos para sugerencias
sub grafo_suggestions {
    my ($col) = @_;
    my %direct = map { $_ => 1 } grafo_neighbors($col);
    my %common_count = ();

    for my $neighbor (keys %direct) {
        for my $second (grafo_neighbors($neighbor)) {
            next if $second eq $col;
            next if exists $direct{$second};
            $common_count{$second}++;
        }
    }

    my @sorted = sort { $common_count{$b} <=> $common_count{$a} } keys %common_count;
    return map { { col => $_, common => $common_count{$_} } } @sorted;
}

# ============================================================
# LISTA CIRCULAR DOBLEMENTE ENLAZADA - SOLICITUDES REABASTECIMIENTO
# ============================================================
sub lcde_push {
    my ($solicitud) = @_;
    my $node = { data => $solicitud, next => undef, prev => undef };

    if (!defined $lista_circular_head) {
        $lista_circular_head = $node;
        $node->{next} = $node;
        $node->{prev} = $node;
    } else {
        my $tail = $lista_circular_head->{prev};
        $tail->{next}                   = $node;
        $node->{prev}                   = $tail;
        $node->{next}                   = $lista_circular_head;
        $lista_circular_head->{prev}    = $node;
    }
    $lista_circular_size++;
    merkle_add_leaf($solicitud);  # registrar en merkle
}

sub lcde_pop_first {
    return undef unless defined $lista_circular_head;
    my $node = $lista_circular_head;

    if ($lista_circular_size == 1) {
        $lista_circular_head = undef;
    } else {
        my $tail = $lista_circular_head->{prev};
        $lista_circular_head = $node->{next};
        $lista_circular_head->{prev} = $tail;
        $tail->{next} = $lista_circular_head;
    }
    $lista_circular_size--;
    return $node->{data};
}

sub lcde_peek_first {
    return undef unless defined $lista_circular_head;
    return $lista_circular_head->{data};
}

sub lcde_get_all {
    my @all;
    return @all unless defined $lista_circular_head;
    my $cur = $lista_circular_head;
    do {
        push @all, $cur->{data};
        $cur = $cur->{next};
    } while ($cur != $lista_circular_head);
    return @all;
}

# ============================================================
# LISTA DOBLEMENTE ENLAZADA - MEDICAMENTOS
# ============================================================
sub med_insert {
    my ($med) = @_;
    my $node = { data => {%$med}, next => undef, prev => undef };
    # Buscar si ya existe por codigo
    my $cur = $med_list_head;
    while (defined $cur) {
        if ($cur->{data}{codigo} eq $med->{codigo}) {
            $cur->{data} = {%$med};
            return;
        }
        $cur = $cur->{next};
    }
    if (!defined $med_list_head) {
        $med_list_head = $node;
        $med_list_tail = $node;
    } else {
        $med_list_tail->{next} = $node;
        $node->{prev} = $med_list_tail;
        $med_list_tail = $node;
    }
}

sub med_search {
    my ($codigo) = @_;
    my $cur = $med_list_head;
    while (defined $cur) {
        return $cur->{data} if $cur->{data}{codigo} eq $codigo;
        $cur = $cur->{next};
    }
    return undef;
}

sub med_update_qty {
    my ($codigo, $delta) = @_;
    my $cur = $med_list_head;
    while (defined $cur) {
        if ($cur->{data}{codigo} eq $codigo) {
            $cur->{data}{cantidad} += $delta;
            return 1;
        }
        $cur = $cur->{next};
    }
    return 0;
}

sub med_get_all {
    my @list;
    my $cur = $med_list_head;
    while (defined $cur) {
        push @list, $cur->{data};
        $cur = $cur->{next};
    }
    return @list;
}

# ============================================================
# BST - EQUIPOS
# ============================================================
sub bst_insert {
    my ($node, $equipo) = @_;
    unless (defined $node) {
        return { key => $equipo->{codigo}, data => {%$equipo}, left => undef, right => undef };
    }
    if ($equipo->{codigo} lt $node->{key}) {
        $node->{left} = bst_insert($node->{left}, $equipo);
    } elsif ($equipo->{codigo} gt $node->{key}) {
        $node->{right} = bst_insert($node->{right}, $equipo);
    } else {
        $node->{data} = {%$equipo};
    }
    return $node;
}

sub bst_search {
    my ($node, $codigo) = @_;
    return undef unless defined $node;
    return $node->{data} if $codigo eq $node->{key};
    if ($codigo lt $node->{key}) { return bst_search($node->{left}, $codigo); }
    else                          { return bst_search($node->{right}, $codigo); }
}

sub bst_update_qty {
    my ($node, $codigo, $delta) = @_;
    return 0 unless defined $node;
    if ($codigo eq $node->{key}) { $node->{data}{cantidad} += $delta; return 1; }
    if ($codigo lt $node->{key}) { return bst_update_qty($node->{left}, $codigo, $delta); }
    return bst_update_qty($node->{right}, $codigo, $delta);
}

sub bst_inorder {
    my ($node, $result) = @_;
    return unless defined $node;
    bst_inorder($node->{left}, $result);
    push @$result, $node->{data};
    bst_inorder($node->{right}, $result);
}

# ============================================================
# ÁRBOL B ORDEN 4 - SUMINISTROS
# ============================================================
my $BTREE_ORDER = 4;  # máximo 3 claves por nodo

sub btree_new_node {
    return { keys => [], data => [], children => [], is_leaf => 1 };
}

sub btree_search {
    my ($node, $codigo) = @_;
    return undef unless defined $node;
    my $i = 0;
    $i++ while ($i < scalar @{$node->{keys}} && $codigo gt $node->{keys}[$i]);
    return $node->{data}[$i] if $i < scalar @{$node->{keys}} && $codigo eq $node->{keys}[$i];
    return undef if $node->{is_leaf};
    return btree_search($node->{children}[$i], $codigo);
}

sub btree_split_child {
    my ($parent, $idx, $child) = @_;
    my $t    = int($BTREE_ORDER / 2);
    my $new  = btree_new_node();
    $new->{is_leaf} = $child->{is_leaf};

    for my $j (0 .. $t-2) {
        push @{$new->{keys}}, $child->{keys}[$t + $j];
        push @{$new->{data}}, $child->{data}[$t + $j];
    }
    unless ($child->{is_leaf}) {
        for my $j (0 .. $t-1) {
            push @{$new->{children}}, $child->{children}[$t + $j];
        }
    }

    my $mid_key  = $child->{keys}[$t-1];
    my $mid_data = $child->{data}[$t-1];

    splice @{$child->{keys}},     $t-1;
    splice @{$child->{data}},     $t-1;
    splice @{$child->{children}}, $t unless $child->{is_leaf};

    splice @{$parent->{keys}},     $idx, 0, $mid_key;
    splice @{$parent->{data}},     $idx, 0, $mid_data;
    splice @{$parent->{children}}, $idx+1, 0, $new;
}

sub btree_insert_nonfull {
    my ($node, $suministro) = @_;
    my $i = scalar(@{$node->{keys}}) - 1;

    if ($node->{is_leaf}) {
        push @{$node->{keys}}, '';
        push @{$node->{data}}, undef;
        while ($i >= 0 && $suministro->{codigo} lt $node->{keys}[$i]) {
            $node->{keys}[$i+1] = $node->{keys}[$i];
            $node->{data}[$i+1] = $node->{data}[$i];
            $i--;
        }
        # Actualizar si existe
        if ($i >= 0 && $suministro->{codigo} eq $node->{keys}[$i]) {
            pop @{$node->{keys}};
            pop @{$node->{data}};
            $node->{data}[$i] = {%$suministro};
            return;
        }
        $node->{keys}[$i+1] = $suministro->{codigo};
        $node->{data}[$i+1] = {%$suministro};
    } else {
        while ($i >= 0 && $suministro->{codigo} lt $node->{keys}[$i]) { $i--; }
        $i++;
        if (scalar @{$node->{children}[$i]{keys}} == $BTREE_ORDER - 1) {
            btree_split_child($node, $i, $node->{children}[$i]);
            $i++ if $suministro->{codigo} gt $node->{keys}[$i];
        }
        btree_insert_nonfull($node->{children}[$i], $suministro);
    }
}

sub btree_insert {
    my ($root, $suministro) = @_;
    unless (defined $root) {
        my $r = btree_new_node();
        push @{$r->{keys}}, $suministro->{codigo};
        push @{$r->{data}}, {%$suministro};
        return $r;
    }
    if (scalar @{$root->{keys}} == $BTREE_ORDER - 1) {
        my $s = btree_new_node();
        $s->{is_leaf} = 0;
        push @{$s->{children}}, $root;
        btree_split_child($s, 0, $root);
        btree_insert_nonfull($s, $suministro);
        return $s;
    }
    btree_insert_nonfull($root, $suministro);
    return $root;
}

sub btree_update_qty {
    my ($node, $codigo, $delta) = @_;
    return 0 unless defined $node;
    my $i = 0;
    $i++ while ($i < scalar @{$node->{keys}} && $codigo gt $node->{keys}[$i]);
    if ($i < scalar @{$node->{keys}} && $codigo eq $node->{keys}[$i]) {
        $node->{data}[$i]{cantidad} += $delta;
        return 1;
    }
    return 0 if $node->{is_leaf};
    return btree_update_qty($node->{children}[$i], $codigo, $delta);
}

sub btree_inorder {
    my ($node, $result) = @_;
    return unless defined $node;
    for my $i (0 .. scalar(@{$node->{keys}}) - 1) {
        btree_inorder($node->{children}[$i], $result) unless $node->{is_leaf};
        push @$result, $node->{data}[$i];
    }
    btree_inorder($node->{children}[-1], $result) if !$node->{is_leaf} && @{$node->{children}};
}

# ============================================================
# ÁRBOL DE MERKLE - INTEGRIDAD DE SOLICITUDES
# ============================================================
sub merkle_hash { return sha256_hex($_[0]); }

sub merkle_add_leaf {
    my ($solicitud) = @_;
    my $str = join("|", map { defined $solicitud->{$_} ? $solicitud->{$_} : '' }
                   sort keys %$solicitud);
    push @merkle_leaves, merkle_hash($str);
}

sub merkle_build {
    my (@leaves) = @_;
    return [] unless @leaves;
    my @level = @leaves;
    my @tree_levels = ([@level]);
    while (scalar @level > 1) {
        my @next;
        for (my $i = 0; $i < scalar @level; $i += 2) {
            if ($i + 1 < scalar @level) {
                push @next, merkle_hash($level[$i] . $level[$i+1]);
            } else {
                push @next, merkle_hash($level[$i] . $level[$i]);
            }
        }
        push @tree_levels, [@next];
        @level = @next;
    }
    return \@tree_levels;
}

sub merkle_root {
    my $tree = merkle_build(@merkle_leaves);
    return '' unless @$tree;
    return $tree->[-1][0] // '';
}

# ============================================================
# COMPRESIÓN LZW - IMPLEMENTACIÓN MANUAL
# ============================================================
sub lzw_compress {
    my ($text) = @_;
    return [] unless defined $text && length($text) > 0;

    my %dict;
    for my $i (0..255) { $dict{chr($i)} = $i; }
    my $next_code = 256;

    my @codes;
    my $w = '';

    for my $c (split //, $text) {
        my $wc = $w . $c;
        if (exists $dict{$wc}) {
            $w = $wc;
        } else {
            push @codes, $dict{$w} if length($w) > 0;
            $dict{$wc} = $next_code++;
            $w = $c;
        }
    }
    push @codes, $dict{$w} if length($w) > 0;
    return \@codes;
}

sub lzw_decompress {
    my ($codes) = @_;
    return '' unless defined $codes && scalar @$codes > 0;

    my %dict;
    for my $i (0..255) { $dict{$i} = chr($i); }
    my $next_code = 256;

    my $result = '';
    my $old    = shift @{my @codes_copy = @$codes};
    $result   .= $dict{$old};
    my $s      = $dict{$old};

    for my $new_code (@codes_copy) {
        my $entry;
        if (exists $dict{$new_code}) {
            $entry = $dict{$new_code};
        } elsif ($new_code == $next_code) {
            $entry = $s . substr($s, 0, 1);
        } else {
            last;
        }
        $result .= $entry;
        $dict{$next_code++} = $s . substr($entry, 0, 1);
        $s = $entry;
    }
    return $result;
}

sub lzw_save {
    my ($filepath, $codes) = @_;
    open my $fh, '>', $filepath or die "No se puede escribir $filepath: $!";
    print $fh join(",", @$codes);
    close $fh;
}

sub lzw_load {
    my ($filepath) = @_;
    return [] unless -f $filepath;
    open my $fh, '<', $filepath or return [];
    my $line = <$fh>;
    close $fh;
    return [] unless defined $line && length($line) > 0;
    my @codes = split /,/, $line;
    return \@codes;
}

# ============================================================
# GESTIÓN DE CHATS
# ============================================================
sub chat_key {
    my ($a, $b) = @_;
    return join("|", sort($a, $b));
}

sub chat_add_message {
    my ($from, $to, $content) = @_;
    my $key = chat_key($from, $to);
    $chats_memory{$key} //= [];
    push @{$chats_memory{$key}}, {
        from      => $from,
        to        => $to,
        content   => $content,
        timestamp => strftime("%Y-%m-%d %H:%M:%S", localtime),
    };
}

sub chat_serialize {
    my ($col) = @_;
    my $text = '';
    for my $key (keys %chats_memory) {
        my ($a, $b) = split /\|/, $key;
        next unless $a eq $col || $b eq $col;
        $text .= "CONV:$a:$b\n";
        for my $msg (@{$chats_memory{$key}}) {
            $text .= "MSG:$msg->{from}:$msg->{to}:$msg->{timestamp}:$msg->{content}\n";
        }
        $text .= "END_CONV\n";
    }
    return $text;
}

sub chat_deserialize {
    my ($text) = @_;
    return unless defined $text && length($text) > 0;
    my @lines = split /\n/, $text;
    my $current_key;
    for my $line (@lines) {
        if ($line =~ /^CONV:(.+):(.+)$/) {
            $current_key = chat_key($1, $2);
            $chats_memory{$current_key} //= [];
        } elsif ($line =~ /^MSG:([^:]+):([^:]+):(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}):(.+)$/ && defined $current_key) {
            push @{$chats_memory{$current_key}}, {
                from      => $1,
                to        => $2,
                timestamp => $3,
                content   => $4,
            };
        }
    }
}

sub chat_save_session {
    my ($col) = @_;
    return unless defined $col;
    my $text = chat_serialize($col);
    return unless length($text) > 0;
    my $codes = lzw_compress($text);
    lzw_save("$CHATS_DIR/$col.lzw", $codes);
}

sub chat_load_session {
    my ($col) = @_;
    my $filepath = "$CHATS_DIR/$col.lzw";
    return unless -f $filepath;
    my $codes = lzw_load($filepath);
    return unless @$codes;
    my $text = lzw_decompress($codes);
    chat_deserialize($text);
}

# ============================================================
# CARGA MASIVA DE DATOS
# ============================================================
sub load_users_json {
    my ($filepath) = @_;
    return unless -f $filepath;
    local $/;
    open my $fh, '<:raw', $filepath or return;
    my $json_text = <$fh>;
    close $fh;
    my $data = eval { decode_json($json_text) };
    return if $@;

    for my $user (@{$data->{usuarios}}) {
        $user->{departamento} //= 'SIN-DEP';
        $user->{departamento} = 'SIN-DEP' unless defined $user->{departamento} && $user->{departamento} ne 'null';
        $avl_root = avl_insert($avl_root, $user);
        hash_insert($user);
        grafo_add_node($user->{numero_colegio});
    }
}

sub load_relations_json {
    my ($filepath) = @_;
    return unless -f $filepath;
    local $/;
    open my $fh, '<:raw', $filepath or return;
    my $json_text = <$fh>;
    close $fh;
    my $data = eval { decode_json($json_text) };
    return if $@;

    for my $rel (@$data) {
        my $key = "$rel->{solicitante}|$rel->{receptor}";
        $solicitudes_grafo{$key} = $rel->{estado};
        if ($rel->{estado} eq 'ACTIVA') {
            grafo_add_edge($rel->{solicitante}, $rel->{receptor});
        }
    }
}

sub load_inventory_json {
    my ($filepath) = @_;
    return unless -f $filepath;
    local $/;
    open my $fh, '<:raw', $filepath or return;
    my $json_text = <$fh>;
    close $fh;
    my $data = eval { decode_json($json_text) };
    return if $@;

    for my $med (@{$data->{medicamentos}}) { med_insert($med); }
    for my $eq  (@{$data->{equipos}})      { $bst_root = bst_insert($bst_root, $eq); }
    for my $sum (@{$data->{suministros}})  { $btree_root = btree_insert($btree_root, $sum); }
}

# ============================================================
# GENERACIÓN DE REPORTES GRAPHVIZ
# ============================================================
sub generate_graph_report {
    my $dot = "graph ColaboracionHospital {\n";
    $dot .= "  rankdir=LR;\n";
    $dot .= "  node [shape=box, style=\"filled,rounded\", fontname=\"Helvetica\", fontsize=10];\n";
    $dot .= "  graph [bgcolor=\"#f8f9fa\", pad=0.5];\n\n";

    # Leyenda de departamentos
    $dot .= "  subgraph cluster_legend {\n";
    $dot .= "    label=\"Leyenda\";\n";
    $dot .= "    style=filled; fillcolor=\"#ecf0f1\";\n";
    for my $dep (sort keys %DEPT_COLORS) {
        my $color = $DEPT_COLORS{$dep};
        (my $label = $DEPT_NAMES{$dep}) =~ s/"//g;
        $dot .= "    legend_$dep [label=\"$label\", fillcolor=\"$color\", fontcolor=white];\n";
    }
    $dot .= "  }\n\n";

    # Nodos
    my @all_users;
    avl_inorder($avl_root, \@all_users);
    for my $user (@all_users) {
        my $col   = $user->{numero_colegio};
        my $dep   = $user->{departamento} // 'SIN-DEP';
        my $color = $DEPT_COLORS{$dep} // '#95A5A6';
        (my $name = $user->{nombre_completo}) =~ s/"//g;
        (my $tipo = $TIPO_NAMES{$user->{tipo_usuario}} // $user->{tipo_usuario}) =~ s/"//g;
        $dot .= "  \"$col\" [label=\"$col\\n$name\\n$dep\\n$tipo\", fillcolor=\"$color\", fontcolor=white];\n";
    }

    $dot .= "\n";

    # Aristas
    my %visited_edges;
    for my $col_a (sort keys %grafo) {
        for my $col_b (sort keys %{$grafo{$col_a}}) {
            my $edge_key = join("|", sort($col_a, $col_b));
            next if $visited_edges{$edge_key};
            $visited_edges{$edge_key} = 1;
            $dot .= "  \"$col_a\" -- \"$col_b\" [color=\"#2c3e50\", penwidth=2];\n";
        }
    }

    $dot .= "}\n";

    my $dot_file = "$REPORTS_DIR/grafo_colaboracion.dot";
    my $png_file = "$REPORTS_DIR/grafo_colaboracion.png";
    open my $fh, '>:utf8', $dot_file or return $png_file;
    print $fh $dot;
    close $fh;
    system("dot -Tpng \"$dot_file\" -o \"$png_file\" 2>/dev/null");
    return $png_file;
}

sub generate_adjacency_report {
    my $dot = "digraph ListaAdyacencia {\n";
    $dot .= "  rankdir=LR;\n";
    $dot .= "  node [shape=record, style=filled, fontname=\"Courier\", fontsize=9];\n";
    $dot .= "  graph [bgcolor=\"#f0f4f8\"];\n\n";

    my @all_users;
    avl_inorder($avl_root, \@all_users);
    my %col_to_name;
    for my $u (@all_users) { $col_to_name{$u->{numero_colegio}} = $u->{nombre_completo}; }

    for my $col (sort keys %grafo) {
        my @neighbors = sort keys %{$grafo{$col}};
        my $dep   = 'SIN-DEP';
        my $color = '#95A5A6';
        if (my $u = avl_search($avl_root, $col)) {
            $dep   = $u->{departamento} // 'SIN-DEP';
            $color = $DEPT_COLORS{$dep} // '#95A5A6';
        }
        (my $name = $col_to_name{$col} // $col) =~ s/["|<>]//g;
        my $label = "{$col\\n$name|{" . join("|", map { "<$_> $_" } @neighbors) . "}}";
        $dot .= "  \"$col\" [label=\"$label\", fillcolor=\"$color\", fontcolor=white];\n";
        for my $nb (@neighbors) {
            $dot .= "  \"$col\":\"$nb\" -> \"$nb\" [color=\"#7f8c8d\", arrowsize=0.7];\n";
        }
    }

    $dot .= "}\n";

    my $dot_file = "$REPORTS_DIR/lista_adyacencia.dot";
    my $png_file = "$REPORTS_DIR/lista_adyacencia.png";
    open my $fh, '>:utf8', $dot_file or return $png_file;
    print $fh $dot;
    close $fh;
    system("dot -Tpng \"$dot_file\" -o \"$png_file\" 2>/dev/null");
    return $png_file;
}

sub generate_hash_report {
    my $dot = "digraph TablaHash {\n";
    $dot .= "  rankdir=LR;\n";
    $dot .= "  node [shape=record, fontname=\"Helvetica\", fontsize=9];\n";
    $dot .= "  graph [bgcolor=\"#fdfefe\"];\n\n";

    my @tipos = ('TIPO-01', 'TIPO-02', 'TIPO-03', 'TIPO-04');
    my @colors = ('#3498DB', '#2ECC71', '#9B59B6', '#F39C12');

    for my $i (0..$#tipos) {
        my $tipo  = $tipos[$i];
        my $color = $colors[$i];
        my $idx   = $i;
        my @users = @{$hash_table[$idx]};
        (my $tipo_name = $TIPO_NAMES{$tipo} // $tipo) =~ s/["/]//g;
        my $count = scalar @users;

        $dot .= "  bucket_$i [label=\"{Bucket $i\\n$tipo\\n($tipo_name)\\n[$count usuarios]}\", ";
        $dot .= "style=filled, fillcolor=\"$color\", fontcolor=white, shape=box];\n";

        my $prev = "bucket_$i";
        for my $j (0..$#users) {
            my $u   = $users[$j];
            (my $n  = $u->{nombre_completo}) =~ s/["|<>]//g;
            (my $col = $u->{numero_colegio}) =~ s/["|<>]//g;
            my $dep = $u->{departamento} // 'SIN-DEP';
            my $nid = "u_${i}_${j}";
            $dot .= "  $nid [label=\"{$col|$n|$dep}\", style=filled, fillcolor=\"#ecf0f1\"];\n";
            $dot .= "  $prev -> $nid [color=\"$color\"];\n";
            $prev = $nid;
        }
        $dot .= "  $prev -> null_$i [label=\"NULL\", style=dashed] ;\n";
        $dot .= "  null_$i [label=\"NULL\", shape=plaintext];\n";
    }

    $dot .= "}\n";

    my $dot_file = "$REPORTS_DIR/tabla_hash.dot";
    my $png_file = "$REPORTS_DIR/tabla_hash.png";
    open my $fh, '>:utf8', $dot_file or return $png_file;
    print $fh $dot;
    close $fh;
    system("dot -Tpng \"$dot_file\" -o \"$png_file\" 2>/dev/null");
    return $png_file;
}

sub generate_merkle_report {
    my $tree = merkle_build(@merkle_leaves);
    my $dot  = "digraph ArbolMerkle {\n";
    $dot .= "  rankdir=TB;\n";
    $dot .= "  node [shape=box, style=filled, fontname=\"Courier\", fontsize=8];\n";
    $dot .= "  graph [bgcolor=\"#f9f9f9\"];\n\n";

    unless (@$tree) {
        $dot .= "  empty [label=\"Sin solicitudes\\nregistradas\", fillcolor=\"#ecf0f1\"];\n";
        $dot .= "}\n";
    } else {
        my @level_colors = ('#E74C3C','#E67E22','#F1C40F','#2ECC71','#3498DB','#9B59B6');
        for my $lv (reverse 0..$#$tree) {
            my $color = $level_colors[$lv % scalar @level_colors];
            for my $ni (0..$#{$tree->[$lv]}) {
                my $id  = "n_${lv}_${ni}";
                my $h   = substr($tree->[$lv][$ni], 0, 12) . "...";
                my $lab = ($lv == $#$tree) ? "ROOT\\n$h" : ($lv == 0 ? "LEAF $ni\\n$h" : "L$lv N$ni\\n$h");
                $dot .= "  $id [label=\"$lab\", fillcolor=\"$color\", fontcolor=white];\n";
            }
        }
        for my $lv (1..$#$tree) {
            for my $ni (0..$#{$tree->[$lv]}) {
                my $pid = "n_${lv}_${ni}";
                my $c1  = "n_" . ($lv-1) . "_" . ($ni*2);
                my $c2  = "n_" . ($lv-1) . "_" . ($ni*2+1);
                $dot .= "  $pid -> $c1;\n" if $ni*2 < scalar @{$tree->[$lv-1]};
                $dot .= "  $pid -> $c2;\n" if $ni*2+1 < scalar @{$tree->[$lv-1]};
            }
        }
        $dot .= "}\n";
    }

    my $dot_file = "$REPORTS_DIR/merkle.dot";
    my $png_file = "$REPORTS_DIR/merkle.png";
    open my $fh, '>:utf8', $dot_file or return $png_file;
    print $fh $dot;
    close $fh;
    system("dot -Tpng \"$dot_file\" -o \"$png_file\" 2>/dev/null");
    return $png_file;
}

sub generate_compression_report {
    my $dot = "digraph CompresionLZW {\n";
    $dot .= "  rankdir=TB;\n";
    $dot .= "  node [shape=box, style=filled, fontname=\"Helvetica\", fontsize=10];\n";
    $dot .= "  graph [bgcolor=\"#f8f9fa\", label=\"Estado de Archivos LZW en chats/\", labelfontsize=14];\n\n";

    my @lzw_files = glob("$CHATS_DIR/*.lzw");

    if (@lzw_files) {
        $dot .= "  folder [label=\"📁 chats/\", fillcolor=\"#F39C12\", fontcolor=white, shape=folder];\n";
        for my $f (@lzw_files) {
            my $fname = $f;
            $fname =~ s|.*/||;
            (my $col = $fname) =~ s/\.lzw$//;
            my $size = -s $f // 0;
            my $codes = lzw_load($f);
            my $nc    = scalar @$codes;
            my $fid   = $col;
            $fid =~ s/-/_/g;
            $dot .= "  file_$fid [label=\"$fname\\nCódigos: $nc\\nTamaño: ${size}B\", fillcolor=\"#3498DB\", fontcolor=white];\n";
            $dot .= "  folder -> file_$fid [color=\"#2c3e50\"];\n";
        }
    } else {
        $dot .= "  folder [label=\"📁 chats/\\n(vacío)\", fillcolor=\"#95A5A6\", fontcolor=white, shape=folder];\n";
        $dot .= "  info   [label=\"No hay sesiones guardadas todavía.\\nInicia sesión y envía mensajes.\", fillcolor=\"#ecf0f1\"];\n";
        $dot .= "  folder -> info;\n";
    }

    $dot .= "}\n";

    my $dot_file = "$REPORTS_DIR/compresion.dot";
    my $png_file = "$REPORTS_DIR/compresion.png";
    open my $fh, '>:utf8', $dot_file or return $png_file;
    print $fh $dot;
    close $fh;
    system("dot -Tpng \"$dot_file\" -o \"$png_file\" 2>/dev/null");
    return $png_file;
}

# ============================================================
# AUTENTICACIÓN
# ============================================================
sub authenticate {
    my ($user_str, $pass) = @_;

    # Admin predeterminado
    if ($user_str eq 'AdminHospital' && $pass eq 'MedTrack2026.') {
        $current_user     = { numero_colegio => 'ADMIN', nombre_completo => 'Administrador Hospital',
                               tipo_usuario => 'TIPO-05', departamento => 'DEP-ADM' };
        $current_is_admin = 1;
        return 1;
    }

    # Buscar por número de colegio en AVL
    my $user = avl_search($avl_root, $user_str);
    if (defined $user && defined $user->{contrasena} && $user->{contrasena} eq $pass) {
        if ($user->{departamento} eq 'SIN-DEP' || !defined $user->{departamento}) {
            return -1;  # Sin departamento asignado
        }
        $current_user     = $user;
        $current_is_admin = 0;
        chat_load_session($user->{numero_colegio});
        return 1;
    }
    return 0;
}

# ============================================================
# INTERFAZ GRÁFICA GTK3
# ============================================================
my $main_window;
my $main_stack;
my %page_refs;

sub show_error {
    my ($msg, $parent) = @_;
    $parent //= $main_window;
    my $dlg = Gtk3::MessageDialog->new($parent, 'destroy-with-parent', 'error', 'ok', $msg);
    $dlg->set_title("Error");
    $dlg->run;
    $dlg->destroy;
}

sub show_info {
    my ($msg, $parent) = @_;
    $parent //= $main_window;
    my $dlg = Gtk3::MessageDialog->new($parent, 'destroy-with-parent', 'info', 'ok', $msg);
    $dlg->set_title("Información");
    $dlg->run;
    $dlg->destroy;
}

sub show_image_dialog {
    my ($png_file, $title) = @_;
    unless (-f $png_file) {
        show_error("No se pudo generar el reporte: $png_file");
        return;
    }

    my $dlg = Gtk3::Dialog->new($title, $main_window, 'destroy-with-parent',
                                'gtk-close' => 'close');
    $dlg->set_default_size(900, 650);

    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');

    my $img = Gtk3::Image->new_from_file($png_file);
    $scroll->add($img);
    $dlg->get_content_area->pack_start($scroll, 1, 1, 0);
    $dlg->show_all;
    $dlg->run;
    $dlg->destroy;
}

# ---- CSS styling ----
sub apply_css {
    my $css = Gtk3::CssProvider->new;
    $css->load_from_data(<<'CSS');
window {
    background-color: #1a1a2e;
}
.sidebar {
    background-color: #16213e;
    border-right: 2px solid #0f3460;
}
.sidebar-btn {
    background: transparent;
    color: #e0e0e0;
    border: none;
    border-radius: 8px;
    padding: 12px 20px;
    font-size: 13px;
    font-weight: 500;
    text-align: left;
    margin: 2px 8px;
    transition: all 0.2s;
}
.sidebar-btn:hover {
    background-color: #0f3460;
    color: #e94560;
}
.sidebar-btn.active {
    background-color: #e94560;
    color: white;
}
.page-title {
    font-size: 22px;
    font-weight: bold;
    color: #e94560;
    margin-bottom: 10px;
}
.card {
    background-color: #16213e;
    border-radius: 12px;
    border: 1px solid #0f3460;
    padding: 16px;
    margin: 6px;
}
.login-box {
    background-color: #16213e;
    border-radius: 16px;
    padding: 40px;
    border: 1px solid #0f3460;
}
.big-btn {
    background-color: #e94560;
    color: white;
    border: none;
    border-radius: 8px;
    padding: 10px 24px;
    font-size: 14px;
    font-weight: bold;
    margin: 4px;
}
.big-btn:hover {
    background-color: #c0392b;
}
.green-btn {
    background-color: #27ae60;
    color: white;
    border: none;
    border-radius: 8px;
    padding: 8px 18px;
    font-weight: bold;
    margin: 4px;
}
.blue-btn {
    background-color: #2980b9;
    color: white;
    border: none;
    border-radius: 8px;
    padding: 8px 18px;
    font-weight: bold;
    margin: 4px;
}
.orange-btn {
    background-color: #e67e22;
    color: white;
    border: none;
    border-radius: 8px;
    padding: 8px 18px;
    font-weight: bold;
    margin: 4px;
}
.field-label {
    color: #aab2bd;
    font-size: 12px;
    margin-bottom: 2px;
}
.header-bar {
    background-color: #0f3460;
    padding: 8px 16px;
    border-bottom: 2px solid #e94560;
}
.stat-number {
    font-size: 28px;
    font-weight: bold;
    color: #e94560;
}
.stat-label {
    font-size: 12px;
    color: #aab2bd;
}
textview {
    background-color: #0d0d1a;
    color: #00ff88;
    font-family: Monospace;
    font-size: 12px;
    border-radius: 8px;
    padding: 8px;
}
entry {
    background-color: #0f3460;
    color: white;
    border: 1px solid #e94560;
    border-radius: 6px;
    padding: 6px 10px;
}
combobox {
    background-color: #0f3460;
    color: white;
}
treeview {
    background-color: #16213e;
    color: #e0e0e0;
}
treeview:selected {
    background-color: #e94560;
    color: white;
}
CSS
    Gtk3::StyleContext::add_provider_for_screen(
        Gtk3::Gdk::Screen::get_default(),
        $css,
        Gtk3::STYLE_PROVIDER_PRIORITY_APPLICATION
    );
}

# ---- Helpers ----
sub make_label {
    my ($text, $css_class, $xalign) = @_;
    my $lbl = Gtk3::Label->new($text);
    $lbl->get_style_context->add_class($css_class) if defined $css_class;
    $lbl->set_xalign($xalign // 0);
    $lbl->set_use_markup(1);
    return $lbl;
}

sub make_button {
    my ($label, $css_class, $cb) = @_;
    my $btn = Gtk3::Button->new_with_label($label);
    $btn->get_style_context->add_class($css_class) if defined $css_class;
    $btn->signal_connect(clicked => $cb) if defined $cb;
    return $btn;
}

sub make_scrolled_treeview {
    my ($store, @cols) = @_;
    my $tv     = Gtk3::TreeView->new($store);
    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($tv);
    for my $i (0..$#cols) {
        my $r = Gtk3::CellRendererText->new;
        my $c = Gtk3::TreeViewColumn->new_with_attributes($cols[$i], $r, text => $i);
        $c->set_resizable(1);
        $c->set_min_width(80);
        $tv->append_column($c);
    }
    return ($tv, $scroll);
}

# ============================================================
# VENTANA DE LOGIN
# ============================================================
sub build_login_page {
    my $box = Gtk3::Box->new('vertical', 0);
    $box->set_halign('center');
    $box->set_valign('center');

    my $card = Gtk3::Box->new('vertical', 12);
    $card->get_style_context->add_class('login-box');
    $card->set_size_request(420, -1);

    # Logo / título
    my $title = make_label("<span font='24' color='#e94560' weight='bold'>🏥 MedTrack F3</span>", undef, 0.5);
    $title->set_xalign(0.5);
    my $sub = make_label("<span color='#aab2bd'>Hospital General San Carlos</span>", undef, 0.5);
    $sub->set_xalign(0.5);

    my $sep = Gtk3::Separator->new('horizontal');

    my $user_lbl  = make_label("Usuario / No. Colegio", 'field-label');
    my $user_entry = Gtk3::Entry->new;
    $user_entry->set_placeholder_text("Ej: COL-10245 o AdminHospital");

    my $pass_lbl  = make_label("Contraseña", 'field-label');
    my $pass_entry = Gtk3::Entry->new;
    $pass_entry->set_visibility(0);
    $pass_entry->set_placeholder_text("••••••••");

    my $login_btn = make_button("Iniciar Sesión", 'big-btn', undef);
    $login_btn->set_hexpand(1);

    my $status_lbl = make_label("", undef, 0.5);
    $status_lbl->set_xalign(0.5);

    my $do_login = sub {
        my $u = $user_entry->get_text;
        my $p = $pass_entry->get_text;
        if (!$u || !$p) { $status_lbl->set_markup("<span color='#e74c3c'>Ingrese usuario y contraseña</span>"); return; }
        my $result = authenticate($u, $p);
        if ($result == 1) {
            build_main_app();
        } elsif ($result == -1) {
            $status_lbl->set_markup("<span color='#f39c12'>Usuario pendiente de asignación de departamento</span>");
        } else {
            $status_lbl->set_markup("<span color='#e74c3c'>Credenciales incorrectas</span>");
        }
    };

    $login_btn->signal_connect(clicked => $do_login);
    $pass_entry->signal_connect(activate => $do_login);

    $card->pack_start($title, 0, 0, 4);
    $card->pack_start($sub, 0, 0, 2);
    $card->pack_start($sep, 0, 0, 12);
    $card->pack_start($user_lbl, 0, 0, 0);
    $card->pack_start($user_entry, 0, 0, 6);
    $card->pack_start($pass_lbl, 0, 0, 0);
    $card->pack_start($pass_entry, 0, 0, 6);
    $card->pack_start($login_btn, 0, 0, 8);
    $card->pack_start($status_lbl, 0, 0, 4);

    $box->pack_start($card, 0, 0, 0);
    return $box;
}

# ============================================================
# APLICACIÓN PRINCIPAL
# ============================================================
sub build_main_app {
    # Destruir el contenido previo del main_window
    for my $child ($main_window->get_children) {
        $main_window->remove($child);
    }

    my $hbox = Gtk3::Box->new('horizontal', 0);

    # ---- Sidebar ----
    my $sidebar = Gtk3::Box->new('vertical', 0);
    $sidebar->get_style_context->add_class('sidebar');
    $sidebar->set_size_request(220, -1);

    # Header en sidebar
    my $sb_header = Gtk3::Box->new('vertical', 4);
    $sb_header->get_style_context->add_class('header-bar');
    $sb_header->set_size_request(220, -1);
    my $sb_title = make_label("<span color='white' font='14' weight='bold'>🏥 MedTrack</span>", undef, 0.5);
    $sb_title->set_xalign(0.5);
    my $user_name = $current_user->{nombre_completo} // 'Usuario';
    my $user_type = $current_is_admin ? 'Administrador' : ($TIPO_NAMES{$current_user->{tipo_usuario}} // '');
    my $sb_user = make_label("<span color='#aab2bd' font='10'>$user_name\n$user_type</span>", undef, 0.5);
    $sb_user->set_xalign(0.5);
    $sb_header->pack_start($sb_title, 0, 0, 2);
    $sb_header->pack_start($sb_user, 0, 0, 2);
    $sidebar->pack_start($sb_header, 0, 0, 8);

    # Stack principal de páginas
    my $stack = Gtk3::Stack->new;
    $stack->set_transition_type('slide-left-right');
    $stack->set_transition_duration(200);
    $main_stack = $stack;

    # Construir páginas según rol
    my @menu_items;

    if ($current_is_admin) {
        push @menu_items,
            ['📊 Dashboard',       'admin_dashboard',   \&build_admin_dashboard],
            ['📥 Carga Masiva',     'admin_carga',       \&build_admin_carga],
            ['🌐 Red Colaboración', 'admin_grafo',       \&build_admin_grafo],
            ['👥 Pendientes',       'admin_pendientes',  \&build_admin_pendientes],
            ['🔍 Directorio Hash',  'admin_hash',        \&build_admin_hash],
            ['📦 Solicitudes',      'admin_solicitudes', \&build_admin_solicitudes],
            ['📈 Reportes',         'admin_reportes',    \&build_admin_reportes];
    } else {
        push @menu_items,
            ['📊 Mi Panel',         'user_dashboard',    \&build_user_dashboard],
            ['📦 Solicitud Insumos','user_insumos',      \&build_user_insumos],
            ['🤝 Colaboradores',    'user_colaboradores',\&build_user_colaboradores],
            ['💬 Mensajería',       'user_chat',         \&build_user_chat],
            ['📈 Reportes',         'user_reportes',     \&build_user_reportes];
    }

    my $first_btn;
    for my $item (@menu_items) {
        my ($label, $page_id, $builder) = @$item;
        my $page = $builder->();
        $stack->add_named($page, $page_id);

        my $btn = make_button($label, 'sidebar-btn', sub {
            $stack->set_visible_child_name($page_id);
        });
        $btn->set_xalign(0);
        $sidebar->pack_start($btn, 0, 0, 1);
        $first_btn = $btn unless defined $first_btn;
    }

    # Spacer + logout
    my $spacer = Gtk3::Box->new('vertical', 0);
    $sidebar->pack_start($spacer, 1, 1, 0);

    my $logout_btn = make_button("🚪 Cerrar Sesión", 'big-btn', sub {
        # Guardar chat al cerrar sesión
        unless ($current_is_admin) {
            chat_save_session($current_user->{numero_colegio});
        }
        $current_user     = undef;
        $current_is_admin = 0;
        for my $child ($main_window->get_children) { $main_window->remove($child); }
        my $login = build_login_page();
        $main_window->add($login);
        $main_window->show_all;
    });
    $sidebar->pack_end($logout_btn, 0, 0, 12);

    $hbox->pack_start($sidebar, 0, 0, 0);
    $hbox->pack_start($stack, 1, 1, 0);

    $main_window->add($hbox);
    $main_window->show_all;
    $stack->set_visible_child_name($menu_items[0][1]) if @menu_items;
}

# ============================================================
# PÁGINAS DE ADMINISTRADOR
# ============================================================
sub build_admin_dashboard {
    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    my $vbox = Gtk3::Box->new('vertical', 16);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>📊 Dashboard del Sistema</span>", undef, 0), 0, 0, 0);

    # Stats cards
    my @all_users;
    avl_inorder($avl_root, \@all_users);
    my $total_users   = scalar @all_users;
    my $pending_users = scalar grep { ($_->{departamento} // 'SIN-DEP') eq 'SIN-DEP' } @all_users;
    my $total_edges   = 0;
    for my $col (keys %grafo) { $total_edges += scalar keys %{$grafo{$col}}; }
    $total_edges /= 2;
    my $total_solicitudes = $lista_circular_size;

    my $stats_box = Gtk3::Box->new('horizontal', 12);
    for my $s (
        ["👥 Usuarios", $total_users, "#3498DB"],
        ["⏳ Pendientes", $pending_users, "#E67E22"],
        ["🔗 Colaboraciones", int($total_edges), "#2ECC71"],
        ["📦 Solicitudes", $total_solicitudes, "#E74C3C"],
    ) {
        my $card = Gtk3::Box->new('vertical', 4);
        $card->get_style_context->add_class('card');
        $card->set_hexpand(1);
        my $num = make_label("<span font='28' weight='bold' color='$s->[2]'>$s->[1]</span>", undef, 0.5);
        $num->set_xalign(0.5);
        my $lbl = make_label("<span color='#aab2bd' font='11'>$s->[0]</span>", undef, 0.5);
        $lbl->set_xalign(0.5);
        $card->pack_start($num, 0, 0, 4);
        $card->pack_start($lbl, 0, 0, 4);
        $stats_box->pack_start($card, 1, 1, 0);
    }
    $vbox->pack_start($stats_box, 0, 0, 8);

    # Merkle root
    my $merkle_card = Gtk3::Box->new('vertical', 6);
    $merkle_card->get_style_context->add_class('card');
    $merkle_card->pack_start(make_label("<span weight='bold' color='#F39C12'>🔒 Raíz del Árbol de Merkle (Integridad de Solicitudes)</span>", undef, 0), 0, 0, 0);
    my $root_hash = merkle_root() || "Sin solicitudes registradas";
    my $hash_lbl = make_label("<span font='Monospace 10' color='#00ff88'>$root_hash</span>", undef, 0);
    $merkle_card->pack_start($hash_lbl, 0, 0, 4);
    $vbox->pack_start($merkle_card, 0, 0, 0);

    # Lista de usuarios recientes
    my $users_card = Gtk3::Box->new('vertical', 8);
    $users_card->get_style_context->add_class('card');
    $users_card->pack_start(make_label("<span weight='bold' color='#3498DB'>👤 Usuarios Registrados (AVL)</span>", undef, 0), 0, 0, 4);

    my $store = Gtk3::ListStore->new(qw(Glib::String Glib::String Glib::String Glib::String Glib::String));
    for my $u (@all_users) {
        my $iter = $store->append;
        $store->set($iter, 0, $u->{numero_colegio}, 1, $u->{nombre_completo},
                    2, $TIPO_NAMES{$u->{tipo_usuario}} // $u->{tipo_usuario},
                    3, $u->{departamento} // 'SIN-DEP', 4, $u->{especialidad} // '');
    }

    my (undef, $tv_scroll) = make_scrolled_treeview($store, 'No. Colegio', 'Nombre', 'Tipo', 'Departamento', 'Especialidad');
    $tv_scroll->set_size_request(-1, 250);
    $users_card->pack_start($tv_scroll, 1, 1, 0);
    $vbox->pack_start($users_card, 1, 1, 0);

    $scroll->add($vbox);
    return $scroll;
}

sub build_admin_carga {
    my $vbox = Gtk3::Box->new('vertical', 16);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>📥 Carga Masiva de Datos</span>", undef, 0), 0, 0, 0);

    # Carga de usuarios
    my $users_card = Gtk3::Box->new('vertical', 8);
    $users_card->get_style_context->add_class('card');
    $users_card->pack_start(make_label("<span weight='bold' color='#3498DB'>👥 Cargar Usuarios (JSON)</span>", undef, 0), 0, 0, 4);

    my $users_path_entry = Gtk3::Entry->new;
    $users_path_entry->set_text("$DATA_DIR/usuarios.json");
    my $load_users_btn = make_button("📂 Seleccionar Archivo", 'blue-btn', sub {
        my $fc = Gtk3::FileChooserDialog->new("Seleccionar JSON de Usuarios", $main_window, 'open',
                                              'gtk-cancel', 'cancel', 'gtk-open', 'accept');
        my $filter = Gtk3::FileFilter->new;
        $filter->add_pattern("*.json");
        $fc->add_filter($filter);
        if ($fc->run eq 'accept') { $users_path_entry->set_text($fc->get_filename); }
        $fc->destroy;
    });

    my $users_status = make_label("", undef, 0);
    my $do_load_users = make_button("⬆️ Cargar Usuarios", 'big-btn', sub {
        my $path = $users_path_entry->get_text;
        if (-f $path) {
            load_users_json($path);
            my @all; avl_inorder($avl_root, \@all);
            my $cnt = scalar @all;
            $users_status->set_markup("<span color='#2ecc71'>✓ $cnt usuarios cargados correctamente</span>");
        } else {
            $users_status->set_markup("<span color='#e74c3c'>✗ Archivo no encontrado: $path</span>");
        }
    });

    my $hr1 = Gtk3::Box->new('horizontal', 8);
    $hr1->pack_start($users_path_entry, 1, 1, 0);
    $hr1->pack_start($load_users_btn, 0, 0, 0);
    $users_card->pack_start($hr1, 0, 0, 0);
    $users_card->pack_start($do_load_users, 0, 0, 0);
    $users_card->pack_start($users_status, 0, 0, 0);
    $vbox->pack_start($users_card, 0, 0, 0);

    # Carga de relaciones
    my $rel_card = Gtk3::Box->new('vertical', 8);
    $rel_card->get_style_context->add_class('card');
    $rel_card->pack_start(make_label("<span weight='bold' color='#2ECC71'>🌐 Cargar Relaciones de Colaboración (JSON)</span>", undef, 0), 0, 0, 4);

    my $rel_path_entry = Gtk3::Entry->new;
    $rel_path_entry->set_text("$DATA_DIR/relaciones.json");
    my $load_rel_btn = make_button("📂 Seleccionar Archivo", 'blue-btn', sub {
        my $fc = Gtk3::FileChooserDialog->new("Seleccionar JSON de Relaciones", $main_window, 'open',
                                              'gtk-cancel', 'cancel', 'gtk-open', 'accept');
        if ($fc->run eq 'accept') { $rel_path_entry->set_text($fc->get_filename); }
        $fc->destroy;
    });

    my $rel_status = make_label("", undef, 0);
    my $do_load_rel = make_button("⬆️ Cargar Relaciones", 'green-btn', sub {
        my $path = $rel_path_entry->get_text;
        if (-f $path) {
            load_relations_json($path);
            my $edges = 0;
            for my $c (keys %grafo) { $edges += scalar keys %{$grafo{$c}}; }
            $rel_status->set_markup("<span color='#2ecc71'>✓ Relaciones cargadas. Aristas en grafo: " . int($edges/2) . "</span>");
        } else {
            $rel_status->set_markup("<span color='#e74c3c'>✗ Archivo no encontrado: $path</span>");
        }
    });

    my $hr2 = Gtk3::Box->new('horizontal', 8);
    $hr2->pack_start($rel_path_entry, 1, 1, 0);
    $hr2->pack_start($load_rel_btn, 0, 0, 0);
    $rel_card->pack_start($hr2, 0, 0, 0);
    $rel_card->pack_start($do_load_rel, 0, 0, 0);
    $rel_card->pack_start($rel_status, 0, 0, 0);
    $vbox->pack_start($rel_card, 0, 0, 0);

    # Carga de inventario
    my $inv_card = Gtk3::Box->new('vertical', 8);
    $inv_card->get_style_context->add_class('card');
    $inv_card->pack_start(make_label("<span weight='bold' color='#F39C12'>📦 Cargar Inventario (JSON)</span>", undef, 0), 0, 0, 4);

    my $inv_path_entry = Gtk3::Entry->new;
    $inv_path_entry->set_text("$DATA_DIR/inventario.json");
    my $load_inv_btn = make_button("📂 Seleccionar Archivo", 'blue-btn', sub {
        my $fc = Gtk3::FileChooserDialog->new("Seleccionar JSON de Inventario", $main_window, 'open',
                                              'gtk-cancel', 'cancel', 'gtk-open', 'accept');
        if ($fc->run eq 'accept') { $inv_path_entry->set_text($fc->get_filename); }
        $fc->destroy;
    });

    my $inv_status = make_label("", undef, 0);
    my $do_load_inv = make_button("⬆️ Cargar Inventario", 'orange-btn', sub {
        my $path = $inv_path_entry->get_text;
        if (-f $path) {
            load_inventory_json($path);
            my @meds; med_get_all(); my @eqs; bst_inorder($bst_root, \@eqs); my @sums; btree_inorder($btree_root, \@sums);
            $inv_status->set_markup("<span color='#2ecc71'>✓ Inventario cargado correctamente</span>");
        } else {
            $inv_status->set_markup("<span color='#e74c3c'>✗ Archivo no encontrado: $path</span>");
        }
    });

    my $hr3 = Gtk3::Box->new('horizontal', 8);
    $hr3->pack_start($inv_path_entry, 1, 1, 0);
    $hr3->pack_start($load_inv_btn, 0, 0, 0);
    $inv_card->pack_start($hr3, 0, 0, 0);
    $inv_card->pack_start($do_load_inv, 0, 0, 0);
    $inv_card->pack_start($inv_status, 0, 0, 0);
    $vbox->pack_start($inv_card, 0, 0, 0);

    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($vbox);
    return $scroll;
}

sub build_admin_grafo {
    my $vbox = Gtk3::Box->new('vertical', 12);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>🌐 Red de Colaboración (Grafo)</span>", undef, 0), 0, 0, 0);

    # Ver grafo
    my $view_btn = make_button("🖼️ Ver Grafo Completo", 'big-btn', sub {
        my $png = generate_graph_report();
        show_image_dialog($png, "Grafo de Colaboración - Red Completa");
    });
    $vbox->pack_start($view_btn, 0, 0, 0);

    # Agregar relación manual
    my $add_card = Gtk3::Box->new('vertical', 8);
    $add_card->get_style_context->add_class('card');
    $add_card->pack_start(make_label("<span weight='bold' color='#3498DB'>➕ Agregar Relación de Colaboración</span>", undef, 0), 0, 0, 4);

    my $col_a_entry = Gtk3::Entry->new; $col_a_entry->set_placeholder_text("No. Colegio A (ej: COL-10245)");
    my $col_b_entry = Gtk3::Entry->new; $col_b_entry->set_placeholder_text("No. Colegio B (ej: COL-10389)");

    my $add_status = make_label("", undef, 0);
    my $add_btn = make_button("✅ Agregar Colaboración", 'green-btn', sub {
        my $a = $col_a_entry->get_text;
        my $b = $col_b_entry->get_text;
        if (!$a || !$b) { $add_status->set_markup("<span color='#e74c3c'>Ingrese ambos números de colegio</span>"); return; }
        unless (avl_search($avl_root, $a)) { $add_status->set_markup("<span color='#e74c3c'>No existe usuario: $a</span>"); return; }
        unless (avl_search($avl_root, $b)) { $add_status->set_markup("<span color='#e74c3c'>No existe usuario: $b</span>"); return; }
        grafo_add_edge($a, $b);
        $add_status->set_markup("<span color='#2ecc71'>✓ Colaboración creada entre $a y $b</span>");
        $col_a_entry->set_text(''); $col_b_entry->set_text('');
    });

    my $hr = Gtk3::Box->new('horizontal', 8);
    $hr->pack_start($col_a_entry, 1, 1, 0);
    $hr->pack_start($col_b_entry, 1, 1, 0);
    $hr->pack_start($add_btn, 0, 0, 0);
    $add_card->pack_start($hr, 0, 0, 0);
    $add_card->pack_start($add_status, 0, 0, 0);
    $vbox->pack_start($add_card, 0, 0, 0);

    # Asignar/Reasignar departamento
    my $dep_card = Gtk3::Box->new('vertical', 8);
    $dep_card->get_style_context->add_class('card');
    $dep_card->pack_start(make_label("<span weight='bold' color='#F39C12'>🏢 Asignar/Reasignar Departamento</span>", undef, 0), 0, 0, 4);

    my $dep_col_entry = Gtk3::Entry->new; $dep_col_entry->set_placeholder_text("No. Colegio del usuario");

    my $dep_combo = Gtk3::ComboBoxText->new;
    for my $dep (sort keys %DEPT_NAMES) {
        next if $dep eq 'SIN-DEP';
        $dep_combo->append_text("$dep - $DEPT_NAMES{$dep}");
    }
    $dep_combo->set_active(0);

    my $dep_status = make_label("", undef, 0);
    my $dep_btn = make_button("🔄 Asignar Departamento", 'orange-btn', sub {
        my $col = $dep_col_entry->get_text;
        my $dep_text = $dep_combo->get_active_text // '';
        my ($dep) = $dep_text =~ /^(DEP-\w+)/;
        unless ($dep) { $dep_status->set_markup("<span color='#e74c3c'>Seleccione un departamento</span>"); return; }
        my $user = avl_search($avl_root, $col);
        unless ($user) { $dep_status->set_markup("<span color='#e74c3c'>Usuario no encontrado: $col</span>"); return; }
        # Actualizar en hash
        hash_remove($col, $user->{tipo_usuario});
        $user->{departamento} = $dep;
        $avl_root = avl_insert($avl_root, $user);  # re-insertar con datos actualizados
        hash_insert($user);
        $dep_status->set_markup("<span color='#2ecc71'>✓ Departamento asignado: $dep a $col</span>");
    });

    my $dep_hr = Gtk3::Box->new('horizontal', 8);
    $dep_hr->pack_start($dep_col_entry, 1, 1, 0);
    $dep_hr->pack_start($dep_combo, 1, 1, 0);
    $dep_hr->pack_start($dep_btn, 0, 0, 0);
    $dep_card->pack_start($dep_hr, 0, 0, 0);
    $dep_card->pack_start($dep_status, 0, 0, 0);
    $vbox->pack_start($dep_card, 0, 0, 0);

    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($vbox);
    return $scroll;
}

sub build_admin_pendientes {
    my $vbox = Gtk3::Box->new('vertical', 12);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>⏳ Usuarios Pendientes de Asignación</span>", undef, 0), 0, 0, 0);

    my $store = Gtk3::ListStore->new(qw(Glib::String Glib::String Glib::String Glib::String));
    my ($tv, $scroll) = make_scrolled_treeview($store, 'No. Colegio', 'Nombre', 'Tipo', 'Especialidad');
    $scroll->set_size_request(-1, 220);

    my $refresh_pending = sub {
        $store->clear;
        my @all; avl_inorder($avl_root, \@all);
        for my $u (@all) {
            next unless ($u->{departamento} // 'SIN-DEP') eq 'SIN-DEP';
            my $iter = $store->append;
            $store->set($iter, 0, $u->{numero_colegio}, 1, $u->{nombre_completo},
                        2, $TIPO_NAMES{$u->{tipo_usuario}} // '', 3, $u->{especialidad} // '');
        }
    };
    $refresh_pending->();

    $vbox->pack_start($scroll, 0, 0, 0);

    # Formulario de asignación
    my $form_card = Gtk3::Box->new('vertical', 8);
    $form_card->get_style_context->add_class('card');
    $form_card->pack_start(make_label("<span weight='bold' color='#F39C12'>Asignar Departamento al Seleccionado</span>", undef, 0), 0, 0, 4);

    my $sel_col_lbl = make_label("Seleccione un usuario de la tabla", undef, 0);
    $tv->signal_connect('cursor-changed', sub {
        my ($tv_sel) = @_;
        my ($model, $iter) = $tv->get_selection->get_selected;
        if (defined $iter) {
            my $col = $model->get($iter, 0);
            $sel_col_lbl->set_text("Seleccionado: $col");
        }
    });

    my $dep_combo2 = Gtk3::ComboBoxText->new;
    for my $dep (sort keys %DEPT_NAMES) {
        next if $dep eq 'SIN-DEP';
        $dep_combo2->append_text("$dep - $DEPT_NAMES{$dep}");
    }
    $dep_combo2->set_active(0);

    my $assign_status = make_label("", undef, 0);
    my $assign_btn = make_button("✅ Asignar Departamento", 'green-btn', sub {
        my ($model, $iter) = $tv->get_selection->get_selected;
        unless (defined $iter) { $assign_status->set_markup("<span color='#e74c3c'>Seleccione un usuario</span>"); return; }
        my $col = $model->get($iter, 0);
        my $dep_text = $dep_combo2->get_active_text // '';
        my ($dep) = $dep_text =~ /^(DEP-\w+)/;
        unless ($dep) { $assign_status->set_markup("<span color='#e74c3c'>Seleccione un departamento</span>"); return; }
        my $user = avl_search($avl_root, $col);
        if ($user) {
            hash_remove($col, $user->{tipo_usuario});
            $user->{departamento} = $dep;
            $avl_root = avl_insert($avl_root, $user);
            hash_insert($user);
            $assign_status->set_markup("<span color='#2ecc71'>✓ Departamento $dep asignado a $col</span>");
            $refresh_pending->();
        }
    });

    my $form_hr = Gtk3::Box->new('horizontal', 8);
    $form_hr->pack_start($sel_col_lbl, 1, 1, 0);
    $form_hr->pack_start($dep_combo2, 1, 1, 0);
    $form_hr->pack_start($assign_btn, 0, 0, 0);
    $form_card->pack_start($form_hr, 0, 0, 0);
    $form_card->pack_start($assign_status, 0, 0, 0);
    $vbox->pack_start($form_card, 0, 0, 0);

    # Refresh btn
    my $refresh_btn = make_button("🔄 Actualizar Lista", 'blue-btn', sub { $refresh_pending->(); });
    $vbox->pack_start($refresh_btn, 0, 0, 0);

    my $outer = Gtk3::ScrolledWindow->new(undef, undef);
    $outer->set_policy('automatic', 'automatic');
    $outer->add($vbox);
    return $outer;
}

sub build_admin_hash {
    my $vbox = Gtk3::Box->new('vertical', 12);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>🔍 Directorio por Tipo (Tabla Hash)</span>", undef, 0), 0, 0, 0);

    my $tipo_combo = Gtk3::ComboBoxText->new;
    for my $t (sort keys %TIPO_NAMES) {
        next if $t eq 'TIPO-05';
        $tipo_combo->append_text("$t - $TIPO_NAMES{$t}");
    }
    $tipo_combo->set_active(0);

    my $store = Gtk3::ListStore->new(qw(Glib::String Glib::String Glib::String Glib::String));
    my (undef, $tv_scroll) = make_scrolled_treeview($store, 'No. Colegio', 'Nombre', 'Departamento', 'Especialidad');
    $tv_scroll->set_size_request(-1, 300);

    my $count_lbl = make_label("", undef, 0);

    my $search_btn = make_button("🔍 Consultar", 'big-btn', sub {
        my $tipo_text = $tipo_combo->get_active_text // '';
        my ($tipo) = $tipo_text =~ /^(TIPO-\d+)/;
        return unless $tipo;
        my $users = hash_get_by_tipo($tipo);
        $store->clear;
        for my $u (@$users) {
            my $iter = $store->append;
            $store->set($iter, 0, $u->{numero_colegio}, 1, $u->{nombre_completo},
                        2, $u->{departamento} // 'SIN-DEP', 3, $u->{especialidad} // '');
        }
        my $cnt = scalar @$users;
        $count_lbl->set_markup("<span color='#2ecc71'>Encontrados: $cnt profesionales de tipo $tipo</span>");
    });

    my $top_hr = Gtk3::Box->new('horizontal', 8);
    $top_hr->pack_start($tipo_combo, 1, 1, 0);
    $top_hr->pack_start($search_btn, 0, 0, 0);
    $vbox->pack_start($top_hr, 0, 0, 0);
    $vbox->pack_start($count_lbl, 0, 0, 0);
    $vbox->pack_start($tv_scroll, 1, 1, 0);

    # Botón ver reporte hash
    my $report_btn = make_button("📊 Ver Reporte Tabla Hash", 'orange-btn', sub {
        my $png = generate_hash_report();
        show_image_dialog($png, "Reporte - Tabla Hash");
    });
    $vbox->pack_start($report_btn, 0, 0, 0);

    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($vbox);
    return $scroll;
}

sub build_admin_solicitudes {
    my $vbox = Gtk3::Box->new('vertical', 12);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>📦 Gestión de Solicitudes de Reabastecimiento</span>", undef, 0), 0, 0, 0);

    my $count_lbl = make_label("", undef, 0);
    my $first_card = Gtk3::Box->new('vertical', 6);
    $first_card->get_style_context->add_class('card');

    my $store = Gtk3::ListStore->new(qw(Glib::String Glib::String Glib::String Glib::String Glib::String Glib::String));
    my (undef, $tv_scroll) = make_scrolled_treeview($store,
        'Departamento', 'Tipo Item', 'Código', 'Nombre', 'Cantidad', 'Fecha');
    $tv_scroll->set_size_request(-1, 250);

    my $refresh_sol = sub {
        $store->clear;
        my @sols = lcde_get_all();
        $count_lbl->set_markup("<span color='#F39C12' font='13' weight='bold'>Solicitudes en cola: " . scalar(@sols) . "</span>");
        for my $s (@sols) {
            my $iter = $store->append;
            $store->set($iter, 0, $s->{departamento}, 1, $s->{tipo_item},
                        2, $s->{codigo}, 3, $s->{nombre},
                        4, $s->{cantidad}, 5, $s->{fecha});
        }
    };
    $refresh_sol->();

    $vbox->pack_start($count_lbl, 0, 0, 0);
    $vbox->pack_start($tv_scroll, 1, 1, 0);

    # Botones
    my $action_status = make_label("", undef, 0);
    my $btns = Gtk3::Box->new('horizontal', 8);

    my $approve_btn = make_button("✅ Aprobar Primera Solicitud", 'green-btn', sub {
        my $sol = lcde_peek_first();
        unless (defined $sol) { $action_status->set_markup("<span color='#e74c3c'>No hay solicitudes en cola</span>"); return; }

        # Verificar stock
        my $ok = 0;
        my $tipo = lc($sol->{tipo_item});
        if ($tipo eq 'medicamento') {
            my $m = med_search($sol->{codigo});
            if ($m && $m->{cantidad} >= $sol->{cantidad}) {
                med_update_qty($sol->{codigo}, -$sol->{cantidad});
                $ok = 1;
            }
        } elsif ($tipo eq 'equipo') {
            my $e = bst_search($bst_root, $sol->{codigo});
            if ($e && $e->{cantidad} >= $sol->{cantidad}) {
                bst_update_qty($bst_root, $sol->{codigo}, -$sol->{cantidad});
                $ok = 1;
            }
        } elsif ($tipo eq 'suministro') {
            my $s = btree_search($btree_root, $sol->{codigo});
            if ($s && $s->{cantidad} >= $sol->{cantidad}) {
                btree_update_qty($btree_root, $sol->{codigo}, -$sol->{cantidad});
                $ok = 1;
            }
        }

        if ($ok) {
            lcde_pop_first();
            $action_status->set_markup("<span color='#2ecc71'>✓ Solicitud aprobada. Stock actualizado.</span>");
        } else {
            $action_status->set_markup("<span color='#e74c3c'>⚠️ Stock insuficiente para aprobar la solicitud</span>");
        }
        $refresh_sol->();
    });

    my $reject_btn = make_button("❌ Rechazar Primera Solicitud", 'big-btn', sub {
        my $sol = lcde_pop_first();
        if (defined $sol) {
            $action_status->set_markup("<span color='#F39C12'>Solicitud rechazada: $sol->{nombre}</span>");
        } else {
            $action_status->set_markup("<span color='#e74c3c'>No hay solicitudes en cola</span>");
        }
        $refresh_sol->();
    });

    my $refresh_btn = make_button("🔄 Actualizar", 'blue-btn', sub { $refresh_sol->(); });

    $btns->pack_start($approve_btn, 0, 0, 0);
    $btns->pack_start($reject_btn, 0, 0, 0);
    $btns->pack_start($refresh_btn, 0, 0, 0);
    $vbox->pack_start($btns, 0, 0, 0);
    $vbox->pack_start($action_status, 0, 0, 0);

    # Merkle
    my $merkle_btn = make_button("🔒 Ver Árbol de Merkle", 'orange-btn', sub {
        my $png = generate_merkle_report();
        show_image_dialog($png, "Árbol de Merkle - Integridad de Solicitudes");
    });
    $vbox->pack_start($merkle_btn, 0, 0, 0);

    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($vbox);
    return $scroll;
}

sub build_admin_reportes {
    my $vbox = Gtk3::Box->new('vertical', 12);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>📈 Reportes Gráficos Avanzados</span>", undef, 0), 0, 0, 0);

    my @reports = (
        ["🌐 Grafo Completo de Colaboraciones",   \&generate_graph_report,       "Grafo No Dirigido - Red de Colaboración"],
        ["📋 Lista de Adyacencia",                \&generate_adjacency_report,   "Lista de Adyacencia del Grafo"],
        ["🔍 Estado de la Tabla Hash",            \&generate_hash_report,        "Tabla Hash - Directorio por Tipo"],
        ["🔒 Árbol de Merkle",                    \&generate_merkle_report,      "Árbol de Merkle - Integridad de Solicitudes"],
        ["📁 Archivos de Compresión LZW",         \&generate_compression_report, "Reporte Compresión LZW - Archivos .lzw"],
    );

    for my $r (@reports) {
        my $card = Gtk3::Box->new('horizontal', 12);
        $card->get_style_context->add_class('card');
        my $lbl = make_label("<span font='13'>$r->[0]</span>", undef, 0);
        $lbl->set_hexpand(1);
        my $btn = make_button("▶ Generar y Ver", 'big-btn', sub {
            my $png = $r->[1]->();
            show_image_dialog($png, $r->[2]);
        });
        $card->pack_start($lbl, 1, 1, 0);
        $card->pack_start($btn, 0, 0, 0);
        $vbox->pack_start($card, 0, 0, 0);
    }

    # Generar todos
    my $all_btn = make_button("🔄 Generar Todos los Reportes", 'green-btn', sub {
        for my $r (@reports) { $r->[1]->(); }
        show_info("Todos los reportes generados en: $REPORTS_DIR");
    });
    $vbox->pack_start($all_btn, 0, 0, 8);

    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($vbox);
    return $scroll;
}

# ============================================================
# PÁGINAS DE USUARIO
# ============================================================
sub build_user_dashboard {
    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    my $vbox = Gtk3::Box->new('vertical', 12);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    my $col  = $current_user->{numero_colegio};
    my $name = $current_user->{nombre_completo};
    my $dep  = $current_user->{departamento} // 'SIN-DEP';
    my $tipo = $TIPO_NAMES{$current_user->{tipo_usuario}} // '';
    my $esp  = $current_user->{especialidad} // '';

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>👤 Mi Panel - $name</span>", undef, 0), 0, 0, 0);

    # Info card
    my $info_card = Gtk3::Box->new('vertical', 8);
    $info_card->get_style_context->add_class('card');
    for my $row (
        ["No. Colegio", $col],
        ["Nombre",      $name],
        ["Tipo",        "$tipo ($current_user->{tipo_usuario})"],
        ["Departamento","$DEPT_NAMES{$dep} ($dep)"],
        ["Especialidad",$esp],
    ) {
        my $hr = Gtk3::Box->new('horizontal', 8);
        my $k  = make_label("<span color='#aab2bd'>$row->[0]:</span>", undef, 0);
        $k->set_size_request(120, -1);
        my $v = make_label("<span color='white' weight='bold'>$row->[1]</span>", undef, 0);
        $hr->pack_start($k, 0, 0, 0);
        $hr->pack_start($v, 1, 1, 0);
        $info_card->pack_start($hr, 0, 0, 2);
    }
    $vbox->pack_start($info_card, 0, 0, 0);

    # Stats usuario
    my @neighbors = grafo_neighbors($col);
    my $n_colabs  = scalar @neighbors;
    my @sugg      = grafo_suggestions($col);
    my $n_sugg    = scalar @sugg;

    my $stats_box = Gtk3::Box->new('horizontal', 12);
    for my $s (
        ["🤝 Colaboradores", $n_colabs, "#2ECC71"],
        ["💡 Sugerencias",   $n_sugg,   "#3498DB"],
    ) {
        my $card = Gtk3::Box->new('vertical', 4);
        $card->get_style_context->add_class('card');
        $card->set_hexpand(1);
        my $num = make_label("<span font='28' weight='bold' color='$s->[2]'>$s->[1]</span>", undef, 0.5);
        $num->set_xalign(0.5);
        my $lbl = make_label("<span color='#aab2bd'>$s->[0]</span>", undef, 0.5);
        $lbl->set_xalign(0.5);
        $card->pack_start($num, 0, 0, 4);
        $card->pack_start($lbl, 0, 0, 4);
        $stats_box->pack_start($card, 1, 1, 0);
    }
    $vbox->pack_start($stats_box, 0, 0, 0);

    $scroll->add($vbox);
    return $scroll;
}

sub build_user_insumos {
    my $vbox = Gtk3::Box->new('vertical', 12);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>📦 Solicitud de Insumos</span>", undef, 0), 0, 0, 0);

    my $dep  = $current_user->{departamento} // 'SIN-DEP';
    my %dep_access = (
        'DEP-MED' => ['medicamento', 'suministro'],
        'DEP-CIR' => ['equipo',      'suministro'],
        'DEP-LAB' => ['equipo'],
        'DEP-FAR' => ['medicamento'],
        'DEP-ADM' => ['medicamento', 'equipo', 'suministro'],
    );
    my @allowed = @{$dep_access{$dep} // []};

    if (!@allowed) {
        $vbox->pack_start(make_label("<span color='#e74c3c'>Sin acceso a inventario. Necesita departamento asignado.</span>", undef, 0), 0, 0, 0);
        my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
        $scroll->set_policy('automatic', 'automatic');
        $scroll->add($vbox);
        return $scroll;
    }

    my $form_card = Gtk3::Box->new('vertical', 8);
    $form_card->get_style_context->add_class('card');
    $form_card->pack_start(make_label("<span weight='bold' color='#3498DB'>Nueva Solicitud de Reabastecimiento</span>", undef, 0), 0, 0, 4);

    my $tipo_combo = Gtk3::ComboBoxText->new;
    for my $t (@allowed) { $tipo_combo->append_text(ucfirst($t)); }
    $tipo_combo->set_active(0);

    my $cod_entry  = Gtk3::Entry->new; $cod_entry->set_placeholder_text("Código del ítem (ej: MED-001)");
    my $qty_entry  = Gtk3::Entry->new; $qty_entry->set_placeholder_text("Cantidad requerida");
    my $mot_entry  = Gtk3::Entry->new; $mot_entry->set_placeholder_text("Motivo clínico de la solicitud");

    # Ver inventario disponible
    my $inv_store = Gtk3::ListStore->new(qw(Glib::String Glib::String Glib::Int));
    my (undef, $inv_scroll) = make_scrolled_treeview($inv_store, 'Código', 'Nombre', 'Cantidad');
    $inv_scroll->set_size_request(-1, 150);

    my $refresh_inv = sub {
        $inv_store->clear;
        my $tipo_sel = lc($tipo_combo->get_active_text // '');
        if ($tipo_sel eq 'medicamento') {
            for my $m (med_get_all()) {
                my $iter = $inv_store->append;
                $inv_store->set($iter, 0, $m->{codigo}, 1, $m->{nombre}, 2, $m->{cantidad});
            }
        } elsif ($tipo_sel eq 'equipo') {
            my @eqs; bst_inorder($bst_root, \@eqs);
            for my $e (@eqs) {
                my $iter = $inv_store->append;
                $inv_store->set($iter, 0, $e->{codigo}, 1, $e->{nombre}, 2, $e->{cantidad});
            }
        } elsif ($tipo_sel eq 'suministro') {
            my @sums; btree_inorder($btree_root, \@sums);
            for my $s (@sums) {
                my $iter = $inv_store->append;
                $inv_store->set($iter, 0, $s->{codigo}, 1, $s->{nombre}, 2, $s->{cantidad});
            }
        }
    };

    $tipo_combo->signal_connect(changed => sub { $refresh_inv->(); });
    $refresh_inv->();

    my $sol_status = make_label("", undef, 0);
    my $submit_btn = make_button("📤 Enviar Solicitud", 'big-btn', sub {
        my $tipo = lc($tipo_combo->get_active_text // '');
        my $cod  = $cod_entry->get_text;
        my $qty  = $qty_entry->get_text;
        my $mot  = $mot_entry->get_text;

        unless ($cod && $qty && $mot) { $sol_status->set_markup("<span color='#e74c3c'>Complete todos los campos</span>"); return; }
        unless ($qty =~ /^\d+$/ && $qty > 0) { $sol_status->set_markup("<span color='#e74c3c'>Cantidad inválida</span>"); return; }

        # Obtener nombre del ítem
        my $nombre = 'Desconocido';
        if ($tipo eq 'medicamento') { my $m = med_search($cod); $nombre = $m->{nombre} if $m; }
        elsif ($tipo eq 'equipo')   { my $e = bst_search($bst_root, $cod); $nombre = $e->{nombre} if $e; }
        elsif ($tipo eq 'suministro') { my $s = btree_search($btree_root, $cod); $nombre = $s->{nombre} if $s; }

        my $sol = {
            departamento => $dep,
            tipo_item    => $tipo,
            codigo       => $cod,
            nombre       => $nombre,
            cantidad     => $qty + 0,
            motivo       => $mot,
            solicitante  => $current_user->{numero_colegio},
            fecha        => strftime("%Y-%m-%d %H:%M:%S", localtime),
        };
        lcde_push($sol);
        $sol_status->set_markup("<span color='#2ecc71'>✓ Solicitud enviada correctamente. En cola: $lista_circular_size</span>");
        $cod_entry->set_text(''); $qty_entry->set_text(''); $mot_entry->set_text('');
    });

    $form_card->pack_start(make_label("Tipo de insumo:", 'field-label'), 0, 0, 0);
    $form_card->pack_start($tipo_combo, 0, 0, 4);
    $form_card->pack_start(make_label("Inventario disponible (doble clic para seleccionar):", 'field-label'), 0, 0, 0);
    $form_card->pack_start($inv_scroll, 0, 0, 4);
    $form_card->pack_start(make_label("Código del ítem:", 'field-label'), 0, 0, 0);
    $form_card->pack_start($cod_entry, 0, 0, 4);
    $form_card->pack_start(make_label("Cantidad requerida:", 'field-label'), 0, 0, 0);
    $form_card->pack_start($qty_entry, 0, 0, 4);
    $form_card->pack_start(make_label("Motivo clínico:", 'field-label'), 0, 0, 0);
    $form_card->pack_start($mot_entry, 0, 0, 4);
    $form_card->pack_start($submit_btn, 0, 0, 4);
    $form_card->pack_start($sol_status, 0, 0, 0);
    $vbox->pack_start($form_card, 0, 0, 0);

    # Autorrelleno al hacer clic en tabla
    my ($tv_inv) = ($inv_scroll->get_child);
    $tv_inv->signal_connect(row_activated => sub {
        my ($t, $path, $col_obj) = @_;
        my $iter = $inv_store->get_iter($path);
        if ($iter) {
            my $c = $inv_store->get($iter, 0);
            $cod_entry->set_text($c);
        }
    });

    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($vbox);
    return $scroll;
}

sub build_user_colaboradores {
    my $vbox = Gtk3::Box->new('vertical', 12);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    my $col = $current_user->{numero_colegio};
    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>🤝 Red de Colaboración</span>", undef, 0), 0, 0, 0);

    # ---- Colaboradores actuales ----
    my $direct_card = Gtk3::Box->new('vertical', 8);
    $direct_card->get_style_context->add_class('card');
    $direct_card->pack_start(make_label("<span weight='bold' color='#2ECC71'>Mis Colaboradores Directos</span>", undef, 0), 0, 0, 4);

    my $dir_store = Gtk3::ListStore->new(qw(Glib::String Glib::String Glib::String Glib::String));
    my (undef, $dir_scroll) = make_scrolled_treeview($dir_store, 'No. Colegio', 'Nombre', 'Departamento', 'Especialidad');
    $dir_scroll->set_size_request(-1, 150);

    my $refresh_direct = sub {
        $dir_store->clear;
        for my $nb (sort grafo_neighbors($col)) {
            my $u = avl_search($avl_root, $nb);
            my $iter = $dir_store->append;
            $dir_store->set($iter, 0, $nb,
                            1, $u ? $u->{nombre_completo} : '?',
                            2, $u ? ($u->{departamento} // 'SIN-DEP') : '?',
                            3, $u ? ($u->{especialidad} // '') : '?');
        }
    };
    $refresh_direct->();
    $direct_card->pack_start($dir_scroll, 1, 1, 0);
    $vbox->pack_start($direct_card, 0, 0, 0);

    # ---- Sugerencias BFS 2 saltos ----
    my $sugg_card = Gtk3::Box->new('vertical', 8);
    $sugg_card->get_style_context->add_class('card');
    $sugg_card->pack_start(make_label("<span weight='bold' color='#3498DB'>💡 Sugerencias de Colaboración (BFS 2 saltos)</span>", undef, 0), 0, 0, 4);

    my $sugg_store = Gtk3::ListStore->new(qw(Glib::String Glib::String Glib::String Glib::Int));
    my (undef, $sugg_scroll) = make_scrolled_treeview($sugg_store, 'No. Colegio', 'Nombre', 'Departamento', 'En Común');
    $sugg_scroll->set_size_request(-1, 140);

    my $refresh_sugg = sub {
        $sugg_store->clear;
        for my $s (grafo_suggestions($col)) {
            my $u = avl_search($avl_root, $s->{col});
            my $iter = $sugg_store->append;
            $sugg_store->set($iter, 0, $s->{col},
                             1, $u ? $u->{nombre_completo} : '?',
                             2, $u ? ($u->{departamento} // 'SIN-DEP') : '?',
                             3, $s->{common});
        }
    };
    $refresh_sugg->();
    $sugg_card->pack_start($sugg_scroll, 1, 1, 0);
    $vbox->pack_start($sugg_card, 0, 0, 0);

    # ---- Enviar solicitud de colaboración ----
    my $send_card = Gtk3::Box->new('vertical', 8);
    $send_card->get_style_context->add_class('card');
    $send_card->pack_start(make_label("<span weight='bold' color='#F39C12'>📤 Enviar Solicitud de Colaboración</span>", undef, 0), 0, 0, 4);

    my $req_entry  = Gtk3::Entry->new; $req_entry->set_placeholder_text("No. Colegio del destinatario");
    my $req_status = make_label("", undef, 0);
    my $req_btn    = make_button("📨 Enviar Solicitud", 'orange-btn', sub {
        my $dest = $req_entry->get_text;
        unless ($dest) { $req_status->set_markup("<span color='#e74c3c'>Ingrese el número de colegio</span>"); return; }
        unless (avl_search($avl_root, $dest)) { $req_status->set_markup("<span color='#e74c3c'>Usuario no encontrado: $dest</span>"); return; }
        if ($dest eq $col) { $req_status->set_markup("<span color='#e74c3c'>No puede enviarse solicitud a sí mismo</span>"); return; }
        if (grafo_are_connected($col, $dest)) { $req_status->set_markup("<span color='#F39C12'>Ya son colaboradores</span>"); return; }
        my $key = "$col|$dest";
        $solicitudes_grafo{$key} = 'PENDIENTE';
        $req_status->set_markup("<span color='#2ecc71'>✓ Solicitud enviada a $dest. Estado: PENDIENTE</span>");
        $req_entry->set_text('');
    });

    my $req_hr = Gtk3::Box->new('horizontal', 8);
    $req_hr->pack_start($req_entry, 1, 1, 0);
    $req_hr->pack_start($req_btn, 0, 0, 0);
    $send_card->pack_start($req_hr, 0, 0, 0);
    $send_card->pack_start($req_status, 0, 0, 0);
    $vbox->pack_start($send_card, 0, 0, 0);

    # ---- Solicitudes recibidas ----
    my $recv_card = Gtk3::Box->new('vertical', 8);
    $recv_card->get_style_context->add_class('card');
    $recv_card->pack_start(make_label("<span weight='bold' color='#E74C3C'>📬 Solicitudes Recibidas</span>", undef, 0), 0, 0, 4);

    my $recv_store = Gtk3::ListStore->new(qw(Glib::String Glib::String Glib::String));
    my ($recv_tv, $recv_scroll) = make_scrolled_treeview($recv_store, 'Solicitante', 'Nombre', 'Estado');
    $recv_scroll->set_size_request(-1, 130);

    my $recv_status = make_label("", undef, 0);

    my $refresh_recv = sub {
        $recv_store->clear;
        for my $key (keys %solicitudes_grafo) {
            next unless $solicitudes_grafo{$key} eq 'PENDIENTE';
            my ($sol, $rec) = split /\|/, $key;
            next unless $rec eq $col;
            my $u = avl_search($avl_root, $sol);
            my $iter = $recv_store->append;
            $recv_store->set($iter, 0, $sol, 1, $u ? $u->{nombre_completo} : '?', 2, 'PENDIENTE');
        }
    };
    $refresh_recv->();

    my $recv_btns = Gtk3::Box->new('horizontal', 8);
    my $accept_btn = make_button("✅ Aceptar", 'green-btn', sub {
        my ($model, $iter) = $recv_tv->get_selection->get_selected;
        unless ($iter) { $recv_status->set_markup("<span color='#e74c3c'>Seleccione una solicitud</span>"); return; }
        my $sol_col = $model->get($iter, 0);
        my $key = "$sol_col|$col";
        $key = "$col|$sol_col" unless exists $solicitudes_grafo{$key};
        $solicitudes_grafo{$key} = 'ACTIVA';
        grafo_add_edge($sol_col, $col);
        $recv_status->set_markup("<span color='#2ecc71'>✓ Colaboración aceptada con $sol_col</span>");
        $refresh_recv->(); $refresh_direct->(); $refresh_sugg->();
    });
    my $reject_recv_btn = make_button("❌ Rechazar", 'big-btn', sub {
        my ($model, $iter) = $recv_tv->get_selection->get_selected;
        unless ($iter) { $recv_status->set_markup("<span color='#e74c3c'>Seleccione una solicitud</span>"); return; }
        my $sol_col = $model->get($iter, 0);
        my $key = "$sol_col|$col";
        $key = "$col|$sol_col" unless exists $solicitudes_grafo{$key};
        $solicitudes_grafo{$key} = 'RECHAZADA';
        $recv_status->set_markup("<span color='#F39C12'>Solicitud rechazada de $sol_col</span>");
        $refresh_recv->();
    });

    $recv_btns->pack_start($accept_btn, 0, 0, 0);
    $recv_btns->pack_start($reject_recv_btn, 0, 0, 0);
    $recv_card->pack_start($recv_scroll, 1, 1, 0);
    $recv_card->pack_start($recv_btns, 0, 0, 0);
    $recv_card->pack_start($recv_status, 0, 0, 0);
    $vbox->pack_start($recv_card, 0, 0, 0);

    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($vbox);
    return $scroll;
}

sub build_user_chat {
    my $vbox = Gtk3::Box->new('vertical', 0);
    my $col  = $current_user->{numero_colegio};

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>💬 Mensajería Interna</span>", undef, 0), 0, 0, 12);
    $vbox->{margin_start} = 16;

    # Panel de colaboradores (izquierda) + chat (derecha)
    my $hpane = Gtk3::Paned->new('horizontal');
    $hpane->set_position(250);

    # ---- Lista de colaboradores ----
    my $colabs_box  = Gtk3::Box->new('vertical', 4);
    $colabs_box->set_margin_start(8); $colabs_box->set_margin_end(8);
    $colabs_box->pack_start(make_label("<span color='#aab2bd' font='11'>Colaboradores</span>", undef, 0), 0, 0, 4);

    my $colabs_store = Gtk3::ListStore->new(qw(Glib::String Glib::String));
    my ($colabs_tv, $colabs_scroll) = make_scrolled_treeview($colabs_store, 'Colegio', 'Nombre');
    $colabs_scroll->set_size_request(230, -1);

    for my $nb (sort grafo_neighbors($col)) {
        my $u = avl_search($avl_root, $nb);
        my $iter = $colabs_store->append;
        $colabs_store->set($iter, 0, $nb, 1, $u ? $u->{nombre_completo} : $nb);
    }

    $colabs_box->pack_start($colabs_scroll, 1, 1, 0);
    $hpane->add1($colabs_box);

    # ---- Panel de chat ----
    my $chat_box   = Gtk3::Box->new('vertical', 8);
    $chat_box->set_margin_start(8); $chat_box->set_margin_end(8);
    $chat_box->set_margin_top(8); $chat_box->set_margin_bottom(8);

    my $chat_partner_lbl = make_label("<span color='#aab2bd'>Seleccione un colaborador para chatear</span>", undef, 0.5);
    $chat_partner_lbl->set_xalign(0.5);
    $chat_box->pack_start($chat_partner_lbl, 0, 0, 0);

    my $chat_scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $chat_scroll->set_policy('automatic', 'automatic');
    my $chat_tv = Gtk3::TextView->new;
    $chat_tv->set_editable(0);
    $chat_tv->set_wrap_mode('word-char');
    $chat_scroll->add($chat_tv);
    $chat_scroll->set_vexpand(1);
    $chat_box->pack_start($chat_scroll, 1, 1, 0);

    my $msg_box  = Gtk3::Box->new('horizontal', 6);
    my $msg_entry = Gtk3::Entry->new;
    $msg_entry->set_placeholder_text("Escribe un mensaje...");
    $msg_entry->set_hexpand(1);
    my $send_btn = make_button("📤 Enviar", 'big-btn', undef);
    $msg_box->pack_start($msg_entry, 1, 1, 0);
    $msg_box->pack_start($send_btn, 0, 0, 0);
    $chat_box->pack_start($msg_box, 0, 0, 0);

    my $current_partner = undef;

    my $refresh_chat = sub {
        return unless defined $current_partner;
        my $buf    = $chat_tv->get_buffer;
        my $key    = chat_key($col, $current_partner);
        my @msgs   = @{$chats_memory{$key} // []};
        my $text   = '';
        for my $m (@msgs) {
            my $who = ($m->{from} eq $col) ? 'Yo' : ($m->{from});
            $text .= "[$m->{timestamp}] $who: $m->{content}\n";
        }
        $buf->set_text($text);
        # Scroll al final
        my $end = $buf->get_end_iter;
        $chat_tv->scroll_to_iter($end, 0, 0, 0, 0);
    };

    $colabs_tv->signal_connect('cursor-changed', sub {
        my ($model, $iter) = $colabs_tv->get_selection->get_selected;
        if ($iter) {
            $current_partner = $model->get($iter, 0);
            my $n = $model->get($iter, 1);
            $chat_partner_lbl->set_markup("<span color='#2ECC71' weight='bold'>Chat con: $n ($current_partner)</span>");
            $refresh_chat->();
        }
    });

    my $do_send = sub {
        return unless defined $current_partner;
        my $text = $msg_entry->get_text;
        return unless $text && $text !~ /^\s*$/;
        unless (grafo_are_connected($col, $current_partner)) {
            show_error("Solo puede chatear con colaboradores directos.", $main_window);
            return;
        }
        chat_add_message($col, $current_partner, $text);
        $msg_entry->set_text('');
        $refresh_chat->();
    };

    $send_btn->signal_connect(clicked => $do_send);
    $msg_entry->signal_connect(activate => $do_send);

    $hpane->add2($chat_box);
    $vbox->pack_start($hpane, 1, 1, 0);

    return $vbox;
}

sub build_user_reportes {
    my $vbox = Gtk3::Box->new('vertical', 12);
    $vbox->set_margin_start(20); $vbox->set_margin_end(20);
    $vbox->set_margin_top(20); $vbox->set_margin_bottom(20);

    $vbox->pack_start(make_label("<span font='20' weight='bold' color='#e94560'>📈 Reportes del Sistema</span>", undef, 0), 0, 0, 0);

    my @reports = (
        ["🌐 Grafo de Colaboraciones",          \&generate_graph_report,       "Grafo No Dirigido"],
        ["📋 Lista de Adyacencia",              \&generate_adjacency_report,   "Lista de Adyacencia"],
        ["📁 Archivos de Compresión LZW",       \&generate_compression_report, "Reporte Compresión LZW"],
        ["🔍 Tabla Hash",                       \&generate_hash_report,        "Tabla Hash - Directorio por Tipo"],
        ["🔒 Árbol de Merkle",                  \&generate_merkle_report,      "Árbol de Merkle"],
    );

    for my $r (@reports) {
        my $card = Gtk3::Box->new('horizontal', 12);
        $card->get_style_context->add_class('card');
        my $lbl = make_label("<span font='13'>$r->[0]</span>", undef, 0);
        $lbl->set_hexpand(1);
        my $btn = make_button("▶ Ver", 'big-btn', sub {
            my $png = $r->[1]->();
            show_image_dialog($png, $r->[2]);
        });
        $card->pack_start($lbl, 1, 1, 0);
        $card->pack_start($btn, 0, 0, 0);
        $vbox->pack_start($card, 0, 0, 0);
    }

    my $scroll = Gtk3::ScrolledWindow->new(undef, undef);
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($vbox);
    return $scroll;
}

# ============================================================
# INICIALIZACIÓN
# ============================================================
sub init_system {
    # Cargar datos de prueba si existen
    load_users_json("$DATA_DIR/usuarios.json")    if -f "$DATA_DIR/usuarios.json";
    load_relations_json("$DATA_DIR/relaciones.json") if -f "$DATA_DIR/relaciones.json";
    load_inventory_json("$DATA_DIR/inventario.json") if -f "$DATA_DIR/inventario.json";
}

# ---- MAIN ----
init_system();

$main_window = Gtk3::Window->new('toplevel');
$main_window->set_title("EDD MedTrack F3 - Hospital General San Carlos");
$main_window->set_default_size(1200, 750);
$main_window->set_position('center');
$main_window->signal_connect(destroy => sub {
    # Guardar todos los chats al cerrar
    if (defined $current_user && !$current_is_admin) {
        chat_save_session($current_user->{numero_colegio});
    }
    Gtk3->main_quit;
});

apply_css();

my $login_box = build_login_page();
$main_window->add($login_box);
$main_window->show_all;

Gtk3->main;
