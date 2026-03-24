#!/bin/bash
# ============================================================
# install.sh - Instalar dependencias en Kali Linux / Debian
# EDD MedTrack Fase 2
# ============================================================

echo "=== Instalando dependencias EDD MedTrack ==="

sudo apt-get update

# GTK3 bindings para Perl
sudo apt-get install -y libgtk3-perl

# Graphviz para reportes
sudo apt-get install -y graphviz

# Módulo JSON para Perl
sudo apt-get install -y libjson-perl

# Verificar instalaciones
echo ""
echo "=== Verificando instalaciones ==="
perl -e "use Gtk3; print '✓ Gtk3 OK\n';" 2>/dev/null || echo "✗ Gtk3 NO disponible"
perl -e "use JSON; print '✓ JSON OK\n';" 2>/dev/null || echo "✗ JSON NO disponible"
dot -V 2>/dev/null && echo "✓ Graphviz OK" || echo "✗ Graphviz NO disponible"

echo ""
echo "=== Para ejecutar la aplicación ==="
echo "  perl main.pl"
