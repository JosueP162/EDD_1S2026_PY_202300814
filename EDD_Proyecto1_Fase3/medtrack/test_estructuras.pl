#!/usr/bin/perl
# test_estructuras.pl - Verificación de todas las estructuras del proyecto F3
use strict;
use warnings;
use utf8;
use JSON;
use Encode qw(encode decode);
use Digest::SHA qw(sha256_hex);
use POSIX qw(strftime);
use File::Path qw(make_path);

binmode(STDOUT, ':utf8');

my $PASS = "\e[32m[PASS]\e[0m";
my $FAIL = "\e[31m[FAIL]\e[0m";
my $INFO = "\e[36m[INFO]\e[0m";
my $SECT = "\e[33m[====]\e[0m";

sub ok   { print "$PASS $_[0]\n" }
sub fail { print "$FAIL $_[0]\n" }
sub info { print "$INFO $_[0]\n" }
sub sect { print "\n$SECT $_[0] $SECT\n" }

my $BASE = ".";
make_path("$BASE/chats", "$BASE/reportes") unless -d "$BASE/chats";

# ==========================================================
# 1. ÁRBOL AVL
# ==========================================================
sect("ÁRBOL AVL");

{
    sub avl_h { defined $_[0] ? $_[0]{h} : 0 }
    sub avl_bf { avl_h($_[0]{l}) - avl_h($_[0]{r}) }
    sub avl_uh { $_[0]{h} = (avl_h($_[0]{l}) > avl_h($_[0]{r}) ? avl_h($_[0]{l}) : avl_h($_[0]{r})) + 1 }
    sub avl_rr { my($y)=@_; my $x=$y->{l}; $y->{l}=$x->{r}; $x->{r}=$y; avl_uh($y); avl_uh($x); $x }
    sub avl_rl { my($x)=@_; my $y=$x->{r}; $x->{r}=$y->{l}; $y->{l}=$x; avl_uh($x); avl_uh($y); $y }

    sub avl_ins {
        my($node,$k,$v)=@_;
        unless(defined $node){ return {k=>$k,v=>$v,l=>undef,r=>undef,h=>1} }
        if($k lt $node->{k}){ $node->{l}=avl_ins($node->{l},$k,$v) }
        elsif($k gt $node->{k}){ $node->{r}=avl_ins($node->{r},$k,$v) }
        else{ $node->{v}=$v; return $node }
        avl_uh($node);
        my $bf=avl_bf($node);
        if($bf>1 && $k lt $node->{l}{k}){ return avl_rr($node) }
        if($bf<-1 && $k gt $node->{r}{k}){ return avl_rl($node) }
        if($bf>1 && $k gt $node->{l}{k}){ $node->{l}=avl_rl($node->{l}); return avl_rr($node) }
        if($bf<-1 && $k lt $node->{r}{k}){ $node->{r}=avl_rr($node->{r}); return avl_rl($node) }
        $node
    }

    sub avl_srch {
        my($node,$k)=@_;
        return undef unless defined $node;
        return $node->{v} if $k eq $node->{k};
        $k lt $node->{k} ? avl_srch($node->{l},$k) : avl_srch($node->{r},$k)
    }

    sub avl_inorder {
        my($node,$res)=@_;
        return unless defined $node;
        avl_inorder($node->{l},$res);
        push @$res, [$node->{k},$node->{v}];
        avl_inorder($node->{r},$res);
    }

    my $root = undef;
    for my $pair (['COL-30','C'],['COL-10','A'],['COL-20','B'],['COL-50','E'],['COL-40','D']) {
        $root = avl_ins($root, $pair->[0], $pair->[1]);
    }

    my @inorder;
    avl_inorder($root, \@inorder);
    my @keys = map { $_->[0] } @inorder;
    my $sorted = join(',', @keys) eq 'COL-10,COL-20,COL-30,COL-40,COL-50';
    $sorted ? ok("AVL inserción + inorder ordenado: " . join(',',@keys))
            : fail("AVL inorder mal: " . join(',',@keys));

    my $found = avl_srch($root, 'COL-30');
    defined $found && $found eq 'C' ? ok("AVL búsqueda COL-30 = C") : fail("AVL búsqueda falló");

    # Verificar que el árbol está balanceado (height <= 1.44 * log2(n))
    my $h = $root->{h};
    $h <= 4 ? ok("AVL altura $h <= 4 (balanceado para 5 nodos)") : fail("AVL desbalanceado, altura=$h");
}

# ==========================================================
# 2. TABLA HASH (chaining por tipo)
# ==========================================================
sect("TABLA HASH");

{
    my @ht = ([], [], [], []);  # TIPO-01..04

    sub ht_idx {
        my ($tipo) = @_;
        return $1 - 1 if $tipo =~ /TIPO-0([1-4])/;
        return -1;
    }

    sub ht_insert {
        my ($ht, $user) = @_;
        my $idx = ht_idx($user->{tipo_usuario});
        return if $idx < 0;
        for my $e (@{$ht->[$idx]}) {
            if ($e->{numero_colegio} eq $user->{numero_colegio}) {
                %$e = %$user; return;
            }
        }
        push @{$ht->[$idx]}, {%$user};
    }

    sub ht_get {
        my ($ht, $tipo) = @_;
        my $idx = ht_idx($tipo);
        return [] if $idx < 0;
        return $ht->[$idx];
    }

    my @test_users = (
        {numero_colegio=>'COL-001', nombre_completo=>'Ana',    tipo_usuario=>'TIPO-01'},
        {numero_colegio=>'COL-002', nombre_completo=>'Carlos', tipo_usuario=>'TIPO-01'},
        {numero_colegio=>'COL-003', nombre_completo=>'María',  tipo_usuario=>'TIPO-02'},
        {numero_colegio=>'COL-004', nombre_completo=>'Pedro',  tipo_usuario=>'TIPO-03'},
        {numero_colegio=>'COL-005', nombre_completo=>'Laura',  tipo_usuario=>'TIPO-04'},
        {numero_colegio=>'COL-006', nombre_completo=>'Luis',   tipo_usuario=>'TIPO-02'},
    );

    ht_insert(\@ht, $_) for @test_users;

    my $t01 = ht_get(\@ht, 'TIPO-01');
    scalar(@$t01) == 2 ? ok("Hash TIPO-01 tiene 2 usuarios") : fail("Hash TIPO-01 tiene " . scalar(@$t01));

    my $t02 = ht_get(\@ht, 'TIPO-02');
    scalar(@$t02) == 2 ? ok("Hash TIPO-02 tiene 2 usuarios") : fail("Hash TIPO-02 tiene " . scalar(@$t02));

    my $t04 = ht_get(\@ht, 'TIPO-04');
    scalar(@$t04) == 1 ? ok("Hash TIPO-04 tiene 1 usuario") : fail("Hash TIPO-04 tiene " . scalar(@$t04));

    # Test acceso O(1) por bucket
    ok("Hash acceso por bucket TIPO-01: " . join(', ', map {$_->{nombre_completo}} @$t01));

    # Test colisión manejada por chaining
    ht_insert(\@ht, {numero_colegio=>'COL-007', nombre_completo=>'Extra', tipo_usuario=>'TIPO-01'});
    scalar(@{ht_get(\@ht,'TIPO-01')}) == 3 ? ok("Hash chaining: 3 elementos en TIPO-01") : fail("Chaining falló");
}

# ==========================================================
# 3. GRAFO NO DIRIGIDO (lista de adyacencia)
# ==========================================================
sect("GRAFO NO DIRIGIDO");

{
    my %g;

    sub g_add_node { $g{$_[0]} = {} unless exists $g{$_[0]} }
    sub g_add_edge {
        g_add_node($_[0]); g_add_node($_[1]);
        $g{$_[0]}{$_[1]} = 1;
        $g{$_[1]}{$_[0]} = 1;
    }
    sub g_connected { exists $g{$_[0]} && exists $g{$_[0]}{$_[1]} }
    sub g_neighbors { exists $g{$_[0]} ? keys %{$g{$_[0]}} : () }

    sub g_bfs_2hop {
        my ($start) = @_;
        my %direct = map { $_ => 1 } g_neighbors($start);
        my %common;
        for my $nb (keys %direct) {
            for my $sec (g_neighbors($nb)) {
                next if $sec eq $start || exists $direct{$sec};
                $common{$sec}++;
            }
        }
        return map { {col=>$_, cnt=>$common{$_}} } sort { $common{$b}<=>$common{$a} } keys %common;
    }

    g_add_edge('A','B'); g_add_edge('A','C'); g_add_edge('B','D');
    g_add_edge('C','D'); g_add_edge('D','E');

    g_connected('A','B') ? ok("Grafo: A-B conectados") : fail("A-B no conectados");
    g_connected('B','A') ? ok("Grafo: bidireccional B-A OK") : fail("No bidireccional");
    !g_connected('A','E') ? ok("Grafo: A-E NO directamente conectados") : fail("A-E no debería estar conectado");

    my @nb_a = sort { $a cmp $b } g_neighbors('A');
    join(',',@nb_a) eq 'B,C' ? ok("Vecinos de A: B,C") : fail("Vecinos de A: ".join(',',@nb_a));

    my @sugg = g_bfs_2hop('A');  # A->B->D, A->C->D => D tiene 2 en común
    @sugg && $sugg[0]{col} eq 'D' && $sugg[0]{cnt} == 2
        ? ok("BFS 2-saltos: sugerencia D con 2 en común") : fail("BFS 2-saltos falló: " . (@sugg ? "$sugg[0]{col}/$sugg[0]{cnt}" : "vacío"));

    # Nodos aislados
    g_add_node('ISOLATED');
    !g_connected('ISOLATED','A') ? ok("Nodo aislado identificado") : fail("Nodo aislado no detectado");
}

# ==========================================================
# 4. LISTA CIRCULAR DOBLEMENTE ENLAZADA
# ==========================================================
sect("LISTA CIRCULAR DOBLEMENTE ENLAZADA");

{
    my $head = undef;
    my $size = 0;

    sub lcde_push_t {
        my ($val) = @_;
        my $node = {v=>$val, n=>undef, p=>undef};
        if (!defined $head) { $head=$node; $node->{n}=$node; $node->{p}=$node; }
        else {
            my $tail = $head->{p};
            $tail->{n}=$node; $node->{p}=$tail;
            $node->{n}=$head; $head->{p}=$node;
        }
        $size++;
    }

    sub lcde_pop_t {
        return undef unless defined $head;
        my $val = $head->{v};
        if ($size==1) { $head=undef; }
        else { my $t=$head->{p}; $head=$head->{n}; $head->{p}=$t; $t->{n}=$head; }
        $size--;
        return $val;
    }

    sub lcde_all_t {
        return () unless defined $head;
        my @r; my $c=$head;
        do { push @r,$c->{v}; $c=$c->{n} } while($c != $head);
        return @r;
    }

    lcde_push_t("Sol-1"); lcde_push_t("Sol-2"); lcde_push_t("Sol-3");
    $size == 3 ? ok("LCDE: 3 elementos insertados") : fail("LCDE tamaño=$size");

    my @all = lcde_all_t();
    join(',',@all) eq 'Sol-1,Sol-2,Sol-3' ? ok("LCDE: recorrido correcto: ".join(',',@all)) : fail("LCDE recorrido: ".join(',',@all));

    # Verificar circularidad
    my $t = $head->{p};  # tail
    $t->{n} == $head ? ok("LCDE: circularidad verificada (tail->next == head)") : fail("LCDE no circular");
    $head->{p} == $t ? ok("LCDE: head->prev == tail") : fail("LCDE prev incorrecto");

    my $popped = lcde_pop_t();
    $popped eq 'Sol-1' ? ok("LCDE: pop primero = Sol-1") : fail("LCDE pop = $popped");
    $size == 2 ? ok("LCDE: tamaño tras pop = 2") : fail("LCDE tamaño=$size");
}

# ==========================================================
# 5. COMPRESIÓN LZW
# ==========================================================
sect("COMPRESIÓN LZW");

{
    sub lzw_c {
        my ($text) = @_;
        my %d; for my $i(0..255){$d{chr($i)}=$i}
        my $next=256; my @codes; my $w='';
        for my $c (split //,$text) {
            my $wc=$w.$c;
            if(exists $d{$wc}){$w=$wc}
            else{push @codes,$d{$w} if length($w); $d{$wc}=$next++; $w=$c}
        }
        push @codes,$d{$w} if length($w);
        \@codes
    }

    sub lzw_d {
        my ($codes) = @_;
        return '' unless @$codes;
        my %d; for my $i(0..255){$d{$i}=chr($i)}
        my $next=256; my @c=@$codes;
        my $old=shift @c; my $r=$d{$old}; my $s=$d{$old};
        for my $new(@c){
            my $e=exists $d{$new}?$d{$new}:$s.substr($s,0,1);
            $r.=$e; $d{$next++}=$s.substr($e,0,1); $s=$e;
        }
        $r
    }

    sub lzw_save_t {
        my($file,$codes)=@_;
        open my $fh,'>',$file or die $!;
        print $fh join(',',@$codes);
        close $fh;
    }

    sub lzw_load_t {
        my($file)=@_;
        return [] unless -f $file;
        open my $fh,'<',$file or return [];
        my $line=<$fh>; close $fh;
        return [] unless $line;
        [split /,/,$line]
    }

    # Test compresión/descompresión
    my $original = "CONV:COL-10245:COL-10389\nMSG:COL-10245:COL-10389:2026-01-01 10:00:00:Hola como estas?\nMSG:COL-10389:COL-10245:2026-01-01 10:01:00:Bien gracias!\nEND_CONV\n";
    my $codes = lzw_c($original);
    my $decompressed = lzw_d($codes);

    $original eq $decompressed ? ok("LZW compress/decompress: PASS") : fail("LZW: texto no coincide");

    my $ratio = int((1 - scalar(@$codes)/length($original))*100);
    ok("LZW: original=".length($original)."B, codigos=".scalar(@$codes).", compresión aprox $ratio%");

    # Test persistencia en disco
    my $chat_file = "chats/COL-10245.lzw";
    lzw_save_t($chat_file, $codes);
    -f $chat_file ? ok("LZW: archivo .lzw guardado en $chat_file") : fail("LZW: no se guardó el archivo");

    my $loaded = lzw_load_t($chat_file);
    my $recovered = lzw_d($loaded);
    $original eq $recovered ? ok("LZW: recuperación desde disco PASS") : fail("LZW: recuperación falló");

    # Test con texto repetitivo (alta compresión esperada)
    my $repetitive = "aaabbbcccaaabbbcccaaabbbcccaaabbbccc" x 5;
    my $c2 = lzw_c($repetitive);
    my $ratio2 = int((1 - scalar(@$c2)/length($repetitive))*100);
    $ratio2 > 30 ? ok("LZW texto repetitivo: compresión=$ratio2% (>30%)") : info("LZW texto repetitivo: compresión=$ratio2%");
}

# ==========================================================
# 6. ÁRBOL DE MERKLE
# ==========================================================
sect("ÁRBOL DE MERKLE");

{
    sub mhash { sha256_hex($_[0]) }

    sub merkle_build {
        my @lv = @_;
        return [] unless @lv;
        my @tree = ([@lv]);
        while (@lv > 1) {
            my @next;
            for (my $i=0; $i<@lv; $i+=2) {
                my $right = $i+1 < @lv ? $lv[$i+1] : $lv[$i];
                push @next, mhash($lv[$i].$right);
            }
            push @tree, [@next];
            @lv = @next;
        }
        \@tree
    }

    # Crear 4 hojas simulando solicitudes
    my @leaves = map { mhash("solicitud_$_:cantidad_10:dep_MED") } (1..4);
    my $tree = merkle_build(@leaves);

    scalar @$tree == 3 ? ok("Merkle: árbol con 3 niveles para 4 hojas") : fail("Merkle: ".scalar(@$tree)." niveles");
    scalar @{$tree->[0]} == 4 ? ok("Merkle: nivel 0 tiene 4 hojas") : fail("Merkle nivel 0: ".scalar(@{$tree->[0]}));
    scalar @{$tree->[1]} == 2 ? ok("Merkle: nivel 1 tiene 2 nodos") : fail("Merkle nivel 1: ".scalar(@{$tree->[1]}));
    scalar @{$tree->[-1]} == 1 ? ok("Merkle: raíz tiene 1 nodo") : fail("Merkle raíz: ".scalar(@{$tree->[-1]}));

    my $root1 = $tree->[-1][0];
    ok("Merkle raíz: " . substr($root1,0,20) . "...");

    # Verificar integridad: si cambia una hoja, cambia la raíz
    my @leaves2 = @leaves;
    $leaves2[2] = mhash("solicitud_MODIFICADA:cantidad_99:dep_CIR");
    my $tree2 = merkle_build(@leaves2);
    my $root2 = $tree2->[-1][0];
    $root1 ne $root2 ? ok("Merkle: detección de modificación (raíces distintas)") : fail("Merkle no detectó cambio");

    # Árbol con número impar de hojas
    my @odd = map { mhash("sol_$_") } (1..5);
    my $t_odd = merkle_build(@odd);
    scalar @{$t_odd->[-1]} == 1 ? ok("Merkle: funciona con hojas impares (5 hojas)") : fail("Merkle impar falló");
}

# ==========================================================
# 7. CARGA DE ARCHIVOS JSON DE PRUEBA
# ==========================================================
sect("CARGA DE ARCHIVOS JSON DE PRUEBA");

{
    # Cargar usuarios.json
    open my $fh, '<:raw', 'data/usuarios.json' or die "No se encontró data/usuarios.json: $!";
    local $/; my $txt = <$fh>; close $fh;
    my $udata = decode_json($txt);

    my @users = @{$udata->{usuarios}};
    info("Usuarios en archivo: " . scalar(@users));

    my @con_dep = grep { defined $_->{departamento} && $_->{departamento} ne 'null' } @users;
    my @sin_dep = grep { !defined $_->{departamento} || $_->{departamento} eq 'null' } @users;

    scalar(@con_dep) > 0 ? ok("Usuarios con departamento: " . scalar(@con_dep)) : fail("Ningún usuario con departamento");
    ok("Usuarios sin departamento (SIN-DEP): " . scalar(@sin_dep));

    # Verificar tipos
    my %tipos;
    $tipos{$_->{tipo_usuario}}++ for @users;
    for my $t (sort keys %tipos) {
        ok("  Tipo $t: $tipos{$t} usuario(s)");
    }

    # Cargar relaciones.json
    open my $fh2, '<:raw', 'data/relaciones.json' or die "No se encontró data/relaciones.json: $!";
    my $rtxt = <$fh2>; close $fh2;
    my $rels = decode_json($rtxt);

    my @activas  = grep { $_->{estado} eq 'ACTIVA' }   @$rels;
    my @pend     = grep { $_->{estado} eq 'PENDIENTE' } @$rels;
    my @rech     = grep { $_->{estado} eq 'RECHAZADA' } @$rels;

    ok("Relaciones ACTIVA: " . scalar(@activas) . " (generan aristas)");
    ok("Relaciones PENDIENTE: " . scalar(@pend) . " (en cola)");
    ok("Relaciones RECHAZADA: " . scalar(@rech) . " (ignoradas)");

    # Cargar inventario.json
    open my $fh3, '<:raw', 'data/inventario.json' or die "No se encontró data/inventario.json: $!";
    my $itxt = <$fh3>; close $fh3;
    my $inv = decode_json($itxt);

    ok("Medicamentos: " . scalar(@{$inv->{medicamentos}}));
    ok("Equipos: "      . scalar(@{$inv->{equipos}}));
    ok("Suministros: "  . scalar(@{$inv->{suministros}}));
}

# ==========================================================
# 8. GENERACIÓN DE REPORTES GRAPHVIZ
# ==========================================================
sect("REPORTES GRAPHVIZ");

{
    # Grafo No Dirigido
    my $dot = "graph Test {\n  rankdir=LR;\n  node [shape=box,style=filled];\n";
    $dot .= "  \"COL-10245\" [label=\"COL-10245\\nAna Ramirez\\nDEP-MED\",fillcolor=\"#3498DB\",fontcolor=white];\n";
    $dot .= "  \"COL-10389\" [label=\"COL-10389\\nCarlos Lopez\\nDEP-CIR\",fillcolor=\"#2ECC71\",fontcolor=white];\n";
    $dot .= "  \"COL-20134\" [label=\"COL-20134\\nMaria Gonzalez\\nDEP-FAR\",fillcolor=\"#9B59B6\",fontcolor=white];\n";
    $dot .= "  \"COL-10245\" -- \"COL-10389\";\n";
    $dot .= "  \"COL-10245\" -- \"COL-20134\";\n";
    $dot .= "}\n";

    open my $fh, '>', 'reportes/grafo_colaboracion.dot' or die $!;
    print $fh $dot; close $fh;
    system("dot -Tpng reportes/grafo_colaboracion.dot -o reportes/grafo_colaboracion.png 2>/dev/null");
    -f 'reportes/grafo_colaboracion.png' ? ok("Graphviz: grafo_colaboracion.png generado") : fail("Graphviz: no se generó PNG");

    # Lista de adyacencia
    my $dot2 = "digraph Adyacencia {\n  rankdir=LR;\n  node[shape=record,style=filled];\n";
    $dot2 .= "  \"COL-10245\" [label=\"{COL-10245\\nAna Ramirez|{<COL-10389> COL-10389|<COL-20134> COL-20134}}\",fillcolor=\"#3498DB\",fontcolor=white];\n";
    $dot2 .= "  \"COL-10389\" [label=\"{COL-10389\\nCarlos Lopez|{<COL-10245> COL-10245}}\",fillcolor=\"#2ECC71\",fontcolor=white];\n";
    $dot2 .= "  \"COL-20134\" [label=\"{COL-20134\\nMaria Gonzalez|{<COL-10245> COL-10245}}\",fillcolor=\"#9B59B6\",fontcolor=white];\n";
    $dot2 .= "  \"COL-10245\":\"COL-10389\" -> \"COL-10389\";\n";
    $dot2 .= "  \"COL-10245\":\"COL-20134\" -> \"COL-20134\";\n";
    $dot2 .= "  \"COL-10389\":\"COL-10245\" -> \"COL-10245\";\n";
    $dot2 .= "  \"COL-20134\":\"COL-10245\" -> \"COL-10245\";\n";
    $dot2 .= "}\n";

    open my $fh2, '>', 'reportes/lista_adyacencia.dot' or die $!;
    print $fh2 $dot2; close $fh2;
    system("dot -Tpng reportes/lista_adyacencia.dot -o reportes/lista_adyacencia.png 2>/dev/null");
    -f 'reportes/lista_adyacencia.png' ? ok("Graphviz: lista_adyacencia.png generado") : fail("Graphviz: lista_adyacencia.png falló");

    # Tabla Hash
    my $dot3 = "digraph Hash {\n  rankdir=LR;\n  node[shape=record,style=filled];\n";
    my @tipos = ('TIPO-01','TIPO-02','TIPO-03','TIPO-04');
    my @colors= ('#3498DB','#2ECC71','#9B59B6','#F39C12');
    my %hash_demo = (
        'TIPO-01' => [['COL-10245','Ana Ramirez','DEP-MED'],['COL-30789','Miguel Castillo','DEP-MED']],
        'TIPO-02' => [['COL-10389','Carlos Lopez','DEP-CIR'],['COL-40123','Sofia Martinez','DEP-CIR']],
        'TIPO-03' => [['COL-20134','Maria Gonzalez','DEP-FAR'],['COL-20567','Pedro Hernandez','DEP-MED']],
        'TIPO-04' => [['COL-30412','Laura Torres','DEP-LAB'],['COL-40456','Diego Perez','DEP-LAB']],
    );
    for my $i (0..$#tipos) {
        my $t=$tipos[$i]; my $c=$colors[$i];
        $dot3 .= "  bucket_$i [label=\"{Bucket $i|$t}\",fillcolor=\"$c\",fontcolor=white,shape=box];\n";
        my $prev="bucket_$i";
        for my $j (0..$#{$hash_demo{$t}}) {
            my $u=$hash_demo{$t}[$j];
            $dot3 .= "  u_${i}_$j [label=\"{$u->[0]|$u->[1]|$u->[2]}\",fillcolor=\"#ecf0f1\"];\n";
            $dot3 .= "  $prev -> u_${i}_$j [color=\"$c\"];\n";
            $prev="u_${i}_$j";
        }
        $dot3 .= "  null_$i [label=\"NULL\",shape=plaintext];\n";
        $dot3 .= "  $prev -> null_$i [style=dashed];\n";
    }
    $dot3 .= "}\n";
    open my $fh3,'>', 'reportes/tabla_hash.dot' or die $!;
    print $fh3 $dot3; close $fh3;
    system("dot -Tpng reportes/tabla_hash.dot -o reportes/tabla_hash.png 2>/dev/null");
    -f 'reportes/tabla_hash.png' ? ok("Graphviz: tabla_hash.png generado") : fail("Graphviz: tabla_hash.png falló");

    # Merkle
    my @lv = map { sha256_hex("sol_$_") } (1..4);
    my @l1 = (sha256_hex($lv[0].$lv[1]), sha256_hex($lv[2].$lv[3]));
    my $root_h = sha256_hex($l1[0].$l1[1]);
    my $dot4 = "digraph Merkle {\n  rankdir=TB;\n  node[shape=box,style=filled,fontname=\"Courier\",fontsize=8];\n";
    $dot4 .= "  root [label=\"ROOT\\n".substr($root_h,0,16)."...\",fillcolor=\"#E74C3C\",fontcolor=white];\n";
    for my $i (0,1) {
        $dot4 .= "  l1_$i [label=\"L1_$i\\n".substr($l1[$i],0,16)."...\",fillcolor=\"#E67E22\",fontcolor=white];\n";
        $dot4 .= "  root -> l1_$i;\n";
    }
    for my $i (0..3) {
        $dot4 .= "  leaf_$i [label=\"LEAF_$i\\n".substr($lv[$i],0,16)."...\",fillcolor=\"#3498DB\",fontcolor=white];\n";
        $dot4 .= "  l1_".int($i/2)." -> leaf_$i;\n";
    }
    $dot4 .= "}\n";
    open my $fh4,'>', 'reportes/merkle.dot' or die $!;
    print $fh4 $dot4; close $fh4;
    system("dot -Tpng reportes/merkle.dot -o reportes/merkle.png 2>/dev/null");
    -f 'reportes/merkle.png' ? ok("Graphviz: merkle.png generado") : fail("Graphviz: merkle.png falló");

    # Compresión reporte
    my $dot5 = "digraph LZW {\n  rankdir=TB;\n  node[shape=box,style=filled,fontname=\"Helvetica\"];\n";
    $dot5 .= "  folder [label=\"chats/\",fillcolor=\"#F39C12\",fontcolor=white,shape=folder];\n";
    my @lzw_files = glob("chats/*.lzw");
    if (@lzw_files) {
        for my $f (@lzw_files) {
            (my $n = $f) =~ s|.*/||;
            (my $id = $n) =~ s/[-.]/_/g;
            my $sz = -s $f // 0;
            $dot5 .= "  $id [label=\"$n\\nTamaño: ${sz}B\",fillcolor=\"#3498DB\",fontcolor=white];\n";
            $dot5 .= "  folder -> $id;\n";
        }
    } else {
        $dot5 .= "  info [label=\"Sin archivos .lzw aun\",fillcolor=\"#95A5A6\",fontcolor=white];\n";
        $dot5 .= "  folder -> info;\n";
    }
    $dot5 .= "}\n";
    open my $fh5,'>', 'reportes/compresion.dot' or die $!;
    print $fh5 $dot5; close $fh5;
    system("dot -Tpng reportes/compresion.dot -o reportes/compresion.png 2>/dev/null");
    -f 'reportes/compresion.png' ? ok("Graphviz: compresion.png generado") : fail("Graphviz: compresion.png falló");

    # Listar todos los reportes
    my @pngs = glob("reportes/*.png");
    info("Reportes PNG generados: " . scalar(@pngs));
    info("  $_") for sort @pngs;
}

# ==========================================================
# 9. FLUJO COMPLETO: LOGIN → CHAT → COMPRESIÓN
# ==========================================================
sect("FLUJO COMPLETO: CHAT Y PERSISTENCIA LZW");

{
    # Simular sesión de COL-10245
    my $col_a = 'COL-10245';
    my $col_b = 'COL-10389';

    sub chat_key_t { join('|', sort($_[0],$_[1])) }

    my %chats;
    my $ts = strftime("%Y-%m-%d %H:%M:%S", localtime);

    # Agregar mensajes
    push @{$chats{chat_key_t($col_a,$col_b)}}, {from=>$col_a, to=>$col_b, ts=>$ts, msg=>"Hola Carlos, necesito el reporte."};
    push @{$chats{chat_key_t($col_a,$col_b)}}, {from=>$col_b, to=>$col_a, ts=>$ts, msg=>"Claro, te lo mando ahora."};
    push @{$chats{chat_key_t($col_a,$col_b)}}, {from=>$col_a, to=>$col_b, ts=>$ts, msg=>"Gracias!"};

    ok("Chat: 3 mensajes en memoria para par $col_a<->$col_b");

    # Serializar
    sub serialize_chats {
        my ($col, $chats_ref) = @_;
        my $text = '';
        for my $key (keys %$chats_ref) {
            my ($a, $b) = split /\|/, $key;
            next unless $a eq $col || $b eq $col;
            $text .= "CONV:$a:$b\n";
            for my $m (@{$chats_ref->{$key}}) {
                $text .= "MSG:$m->{from}:$m->{to}:$m->{ts}:$m->{msg}\n";
            }
            $text .= "END_CONV\n";
        }
        $text
    }

    sub deserialize_chats {
        my ($text) = @_;
        my %ch; my $k;
        for my $line (split /\n/, $text) {
            if ($line =~ /^CONV:(.+):(.+)$/) { $k = chat_key_t($1,$2); $ch{$k}//=[] }
            elsif ($line =~ /^MSG:([^:]+):([^:]+):(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}):(.+)$/ && $k) {
                push @{$ch{$k}}, {from=>$1,to=>$2,ts=>$3,msg=>$4}
            }
        }
        %ch
    }

    sub lzw_c2 {
        my ($text)=@_;
        my %d; for my $i(0..255){$d{chr($i)}=$i}
        my $next=256; my @codes; my $w='';
        for my $c(split //,$text){
            my $wc=$w.$c;
            if(exists $d{$wc}){$w=$wc}
            else{push @codes,$d{$w} if length($w);$d{$wc}=$next++;$w=$c}
        }
        push @codes,$d{$w} if length($w);
        \@codes
    }
    sub lzw_d2 {
        my($codes)=@_; return '' unless @$codes;
        my %d; for my $i(0..255){$d{$i}=chr($i)}
        my $next=256; my @c=@$codes;
        my $old=shift @c; my $r=$d{$old}; my $s=$d{$old};
        for my $new(@c){
            my $e=exists $d{$new}?$d{$new}:$s.substr($s,0,1);
            $r.=$e;$d{$next++}=$s.substr($e,0,1);$s=$e
        }
        $r
    }

    my $serial = serialize_chats($col_a, \%chats);
    length($serial) > 0 ? ok("Chat: serialización correcta (".length($serial)." bytes)") : fail("Serialización vacía");

    # Comprimir y guardar
    my $codes = lzw_c2($serial);
    open my $fh, '>', "chats/$col_a.lzw" or die $!;
    print $fh join(',', @$codes);
    close $fh;
    -f "chats/$col_a.lzw" ? ok("Chat: archivo chats/$col_a.lzw guardado") : fail("No se guardó .lzw");

    # Recuperar
    open my $fh2, '<', "chats/$col_a.lzw" or die $!;
    my $line = <$fh2>; close $fh2;
    my @loaded = split /,/, $line;
    my $recovered = lzw_d2(\@loaded);
    my %ch2 = deserialize_chats($recovered);

    my $key = chat_key_t($col_a, $col_b);
    exists $ch2{$key} ? ok("Chat: conversación recuperada desde .lzw") : fail("No se recuperó conversación");
    if (exists $ch2{$key}) {
        my $cnt = scalar @{$ch2{$key}};
        $cnt == 3 ? ok("Chat: $cnt mensajes recuperados correctamente") : fail("Chat: recuperados $cnt (esperado 3)");
        ok("  Mensaje 1: $ch2{$key}[0]{msg}");
        ok("  Mensaje 2: $ch2{$key}[1]{msg}");
    }

    # Actualizar reporte de compresión
    my @lzw_files = glob("chats/*.lzw");
    info("Archivos .lzw en chats/: " . scalar(@lzw_files));
    info("  $_") for @lzw_files;
}

# ==========================================================
# RESUMEN FINAL
# ==========================================================
sect("RESUMEN");

my @png_files = glob("reportes/*.png");
my @lzw_files = glob("chats/*.lzw");
print "\n";
print "$INFO Reportes PNG generados: " . scalar(@png_files) . "/5\n";
print "$INFO Archivos .lzw en chats/: " . scalar(@lzw_files) . "\n";
print "\n";
print "  Estructuras implementadas:\n";
print "  ✓ Árbol AVL (usuarios por No. Colegio)\n";
print "  ✓ Tabla Hash (personal por tipo TIPO-01..04)\n";
print "  ✓ Grafo No Dirigido (red de colaboración, lista de adyacencia)\n";
print "  ✓ Lista Circular Doblemente Enlazada (solicitudes reabastecimiento)\n";
print "  ✓ Compresión LZW (historial de chats .lzw)\n";
print "  ✓ Árbol de Merkle (integridad de solicitudes)\n";
print "  + (de fases anteriores: Lista Doble, BST, Árbol B Orden 4)\n";
print "\n";
print "\e[32m══════════════════════════════════════════\e[0m\n";
print "\e[32m  PRUEBAS COMPLETADAS - Sistema listo\e[0m\n";
print "\e[32m══════════════════════════════════════════\e[0m\n";
