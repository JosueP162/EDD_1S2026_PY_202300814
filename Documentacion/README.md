# EDD MedTrack - Manual Técnico
## Estructuras de Datos - USAC Ingeniería en Ciencias y Sistemas
## Primer Semestre 2026

---

## Descripción

Sistema de gestión de inventario hospitalario para el Hospital General San Carlos, desarrollado en Perl como aplicación de consola. Permite controlar medicamentos, proveedores, solicitudes de reabastecimiento y generar reportes con Graphviz.

---

## Estructura del proyecto

```
EDD_Proyecto1_Fase1/
├── main.pl
├── Estructuras/
│   ├── Nodo.pm
│   ├── ListaDoble.pm
│   ├── ListaCircular.pm
│   ├── ListaCircularDoble.pm
│   └── MatrizDispersa.pm
├── Modelos/
│   ├── Medicamento.pm
│   ├── Usuario.pm
│   ├── Solicitud.pm
│   ├── Proveedor.pm
│   └── Entrega.pm
├── Servicios/
│   ├── ServicioInventario.pm
│   ├── ServicioSolicitudes.pm
│   ├── ServicioProveedores.pm
│   └── ServicioArchivos.pm
├── Controladores/
│   ├── ControladorAdmin.pm
│   ├── ControladorUsuario.pm
│   └── ControladorReportes.pm
├── Reportes/
│   └── GeneradorGraphviz.pm
├── datos/
│   └── medicamentos.csv
└── reportes/
```

---

## Estructuras de datos implementadas

### Nodo (Estructuras/Nodo.pm)

Nodo genérico base para todas las listas. Contiene el dato almacenado y dos punteros: `next` y `prev`. Se reutiliza en todas las estructuras enlazadas del sistema.

---

### Lista Doblemente Enlazada (Estructuras/ListaDoble.pm)

Se usa para el inventario de medicamentos. Cada nodo apunta al siguiente y al anterior, y los medicamentos se insertan ordenados por código en todo momento.

Se eligió esta estructura porque el inventario necesita orden, búsqueda por código y eliminación desde cualquier posición.

```
HEAD <-> [MED001] <-> [MED002] <-> [MED003] <-> TAIL
```

Métodos implementados: `insertar_ordenado`, `buscar`, `actualizar_cantidad`, `eliminar`, `recorrer`, `generar_dot`.

---

### Lista Circular Simple (Estructuras/ListaCircular.pm)

Se usa para el historial de entregas de cada proveedor. El último nodo apunta de vuelta al head, formando un ciclo. Solo se necesita agregar y recorrer, no eliminar.

```
HEAD -> [Entrega1] -> [Entrega2] -> [Entrega3] -> (vuelve a HEAD)
```

Métodos implementados: `agregar`, `recorrer`.

---

### Lista Circular Doblemente Enlazada (Estructuras/ListaCircularDoble.pm)

Se usa para la cola de solicitudes pendientes. Combina punteros dobles con circularidad: el tail apunta al head y el head al tail. Funciona como cola FIFO, los usuarios agregan al final y el admin procesa desde el frente.

```
HEAD <-> [Sol#1] <-> [Sol#2] <-> [Sol#3] <-> (vuelve a HEAD)
```

Métodos implementados: `agregar`, `obtener_primera`, `eliminar_primera`, `buscar`, `recorrer`, `generar_dot`.

---

### Matriz Dispersa (Estructuras/MatrizDispersa.pm)

Se usa para comparar precios de medicamentos entre laboratorios. En lugar de una matriz completa NxM donde la mayoría de celdas estarían vacías, solo se almacenan las celdas con valor real.

Cada NodoMatriz tiene dos punteros: `siguiente_fila` (mismo laboratorio) y `siguiente_col` (mismo medicamento). Las cabeceras se guardan en dos hashes: uno por laboratorio y otro por medicamento.

```
           [Amoxil]    [Diclofenaco]
              |               |
[LabFarma] -> nodo1  ->    nodo2
               |
[GenericLab] -> nodo3
```

Para consultar todos los laboratorios que fabrican un medicamento se recorre solo su columna, sin tocar datos de otros medicamentos.

Métodos implementados: `insertar`, `consultar_medicamento`, `consultar_laboratorio`, `generar_dot`.

---

## Decisiones de diseño

**Singleton en servicios:** Los servicios usan una variable `$instancia` de paquete para garantizar que solo exista una instancia de cada estructura durante toda la ejecución. Esto evita inconsistencias entre módulos.

**Separación en capas:** Modelos (datos), Servicios (lógica de negocio) y Controladores (interacción con usuario). Facilita el mantenimiento y el código queda más ordenado.

**Persistencia JSON:** Los usuarios se cargan desde JSON al inicio. Los reportes de auditoría también se exportan en JSON para integración externa, como lo pide el enunciado.

**Carga CSV:** Se omite la primera línea de encabezado y se valida cada registro antes de insertarlo en la lista doble.

---

## Reportes Graphviz

El módulo `GeneradorGraphviz` genera archivos `.dot` y los compila a `.png` con el comando `dot`.

- `reportes/inventario.png` — Lista doblemente enlazada
- `reportes/solicitudes.png` — Lista circular doblemente enlazada
- `reportes/proveedores.png` — Lista circular de listas
- `reportes/matriz.png` — Matriz dispersa

---

## Requisitos

- Perl 5.10+
- Graphviz instalado y `dot` en PATH
- Módulo JSON de Perl (`cpan JSON`)

## Ejecución

```bash
perl main.pl
```

Formato del CSV para carga masiva:
```
codigo,nombre,principio_activo,laboratorio,precio_unitario,cantidad,fecha_vencimiento,nivel_minimo
MED001,Tylenol,Paracetamol,LabFarma,2.50,5000,2026-12-31,500
```

---

Proyecto desarrollado individualmente.
Universidad San Carlos de Guatemala — Estructuras de Datos 2026