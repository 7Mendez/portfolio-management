# Protocolo de rendimiento e integración

Plan v8 · Ejecución local · [Reglas](business-rules.md) · [Matriz funcional](test-matrix.md)

Medir el costo de una llamada pública de reequilibrio y el procesamiento secuencial de carteras independientes. Se excluyen red, base de datos, Rails y ejecución de órdenes. Un lote de carteras no mide usuarios concurrentes ni latencia en producción.

## Hipótesis y aceptación

Con n posiciones y m objetivos, se espera tiempo y espacio adicional O(n + m), con precisión numérica acotada y búsquedas promedio constantes por símbolo. Indexar ambas entradas, sumar posiciones una vez y recorrer la unión un número constante de veces. Evitar búsquedas lineales repetidas, ordenar movimientos por defecto o recalcular el total por activo.

| ID | Criterio | Evidencia requerida |
|---|---|---|
| NFR-01 | Tiempo lineal esperado | Revisar recorridos y comparar mediana por activo al multiplicar el tamaño por diez. Investigar aumentos sostenidos. |
| NFR-02 | Espacio adicional lineal | Identificar índices y resultados retenidos. Registrar asignaciones por activo. Contar objetos no mide bytes ni memoria máxima. |
| NFR-03 | Sin búsquedas cuadráticas | Revisar acceso por símbolo, especialmente con conjuntos disjuntos. Una búsqueda completa por cada activo incumple el criterio. |
| NFR-04 | Aislamiento entre portfolios | Cada resultado de lote coincide con su ejecución individual y con INV-10. |
| NFR-05 | Determinismo | Repetir misma semilla y permutar entradas según INV-03 e INV-08. |
| NFR-06 | Sin estado global mutable | Revisar dependencias y verificar INV-02 antes y después del lote. |
| NFR-07 | Reproducibilidad | Conservar parámetros, entorno, muestras y resultados por escenario. |
| NFR-08 | Correctitud bajo carga | Validar importes, cantidades, unicidad, conservación del capital y efectivo antes de aceptar cada medición. |
| NFR-09 | Aislamiento de producción | En proceso limpio y con Bundler excluyendo development y test, cargar la biblioteca desde lib y reproducir RB-02. Verificar que RSpec, Rake, SimpleCov y RuboCop no se cargaron. |
| NFR-10 | Calidad | RSpec sin fallos ni pendientes, trazabilidad de la matriz, RuboCop con RSpec y Performance sin infracciones, cobertura de líneas y ramas registrada. |
| NFR-11 | Volumen y campos del registro | Mantener el benchmark del dominio sin E/S. En una comprobación separada de integración con PERF-01 y PERF-05, verificar un evento por solicitud con los mismos campos y sin listas de activos. |

## Generación y oráculos independientes

Semilla fija 2026 para permutar símbolos. En el escenario base de N activos pares, todos cuestan 10, el paso es 1 y cada peso es 100/N por ciento. Alternar cantidades 3 y 1. Cada posición final tiene 2 unidades. El valor total es 20 × N, con N/2 compras y N/2 ventas de una unidad, sin sobrante. Usar decimales exactos, incluso para N = 100000.

| ID | Carga | Resultado esperado por ejecución |
|---|---|---|
| PERF-01 | 10 activos | 10 operaciones, capital 200 |
| PERF-02 | 100 activos | 100 operaciones, capital 2000 |
| PERF-03 | 1000 activos | 1000 operaciones, capital 20000 |
| PERF-04 | 10000 activos | 10000 operaciones, capital 200000 |
| PERF-05 | 100000 activos | 100000 operaciones, capital 2000000 |
| PERF-06 | 100 carteras × 10 activos | 1000 operaciones totales |
| PERF-07 | 1000 carteras × 20 activos | 20000 operaciones totales |
| PERF-08 | 10000 carteras × 20 activos | 200000 operaciones totales |
| PERF-09 | 1000 activos con 2 unidades cada uno | Ninguna operación |
| PERF-10 | 1000 activos, primera mitad con 3 y segunda con 1 | 500 ventas y 500 compras de una unidad |
| PERF-11 | 1000 posiciones de 2 unidades y 1000 objetivos distintos a 10, pesos iguales | 1000 ventas y 1000 compras de 2 unidades, sin sobrante |
| PERF-12 | 100 copias de RB-11 con símbolos únicos en una cartera. Cada META y AAPL recibe 0.5% del total | 300 operaciones, capital 1000000 y sobrante 20200 |
| PERF-13 | 1000 activos a 10, paso 0.000001, 2 unidades cada uno, pesos alternos 0.09999995% y 0.10000005% | 500 ventas y 500 compras de 0.000001, sin sobrante |
| PERF-14 | Una posición de 10 y 1000 objetivos a 10 con peso 0.1% y paso 1 | Vender la posición, comprar S0 por desempate, sin sobrante |

En lotes, alternar para cada usuario qué símbolos empiezan con 3 unidades. Medir por lote completo y reportar carteras por segundo. No extrapolar la latencia individual del promedio del lote.

## Procedimiento

1. Registrar revisión de código, fecha, Ruby, JIT, Bundler, versiones bloqueadas, SO, CPU, RAM y semilla. Usar proceso sin SimpleCov ni RSpec para medir.
2. Generar datos antes de iniciar el reloj. Incluir en el tiempo los índices que construye el propio reequilibrio. Ejecutar una comprobación previa contra los importes definidos arriba.
3. Hacer tres calentamientos y 30 muestras por escenario. Para PERF-05 y PERF-08, un calentamiento y cinco muestras exploratorias. Si una llamada es demasiado corta, agrupar llamadas y registrar el factor. Evitar imprimir, generar datos o validar dentro del intervalo.
4. Usar reloj monotónico. Tomar diferencias de GC.stat para objetos asignados y ciclos de GC. Mantener activo el recolector. Validar las salidas fuera del intervalo. Descartar como evidencia de velocidad cualquier ejecución con resultados incorrectos.
5. Reportar mediana, P95 por rango más próximo solo con al menos 30 muestras, rendimiento global, objetos por llamada y ciclos de GC. Identificar si la muestra mide una llamada, un promedio agrupado o un lote. Comparar crecimiento solo en PERF-01 a PERF-05.
6. Ejecutar por separado las tareas previstas de Rake para benchmark estándar, lotes y estrés. Registrar interrupciones o recursos insuficientes. No fijar umbrales absolutos antes de disponer de una línea base comparable.

## Registro de resultados v8

25 de diciembre de 2026 · versión 0.1.0 · Ruby 3.2.2 arm64-darwin23 sin YJIT · macOS 14.5 · Bundler 2.5.18 · BigDecimal 3.2.3 · semilla base 2026. El entorno impidió obtener el modelo de CPU y la memoria física. El resto de versiones figura en Gemfile.lock.

```sh
bundle exec rake benchmark
bundle exec rake benchmark:batch
bundle exec rake benchmark:stress
```

Cada muestra cronometró una cartera, salvo PERF-06 a PERF-08 que miden el lote secuencial completo. Las 14 cargas superaron la comprobación de operaciones por símbolo, efectivo y avisos. Los objetos son una media entera por cartera y GC es el total de ciclos durante las muestras. El guion indica cinco muestras, insuficientes para informar P95.

| ID | Mediana ms | P95 ms | Carteras/s | Objetos/cartera | GC |
|---|---:|---:|---:|---:|---:|
| PERF-01 | 0.0435 | 0.22 | 15337.43 | 330 | 1 |
| PERF-02 | 0.627 | 0.732 | 1603.33 | 3110 | 10 |
| PERF-03 | 5.8265 | 6.624 | 166.61 | 31016 | 17 |
| PERF-04 | 90.9475 | 106.875 | 11.12 | 310018 | 79 |
| PERF-05 | 1123.851 | - | 0.87 | 3100020 | 15 |
| PERF-06 | 7.1785 | 10.901 | 12553.09 | 326 | 50 |
| PERF-07 | 169.96 | 224.298 | 5746.46 | 636 | 136 |
| PERF-08 | 1761.493 | - | 5565.75 | 636 | 23 |
| PERF-09 | 5.0195 | 6.353 | 210.54 | 21019 | 4 |
| PERF-10 | 7.7815 | 26.342 | 104.51 | 31016 | 6 |
| PERF-11 | 15.3535 | 34.831 | 56.43 | 58020 | 20 |
| PERF-12 | 1.9615 | 2.675 | 505.04 | 8920 | 3 |
| PERF-13 | 8.0865 | 9.745 | 121.36 | 31016 | 11 |
| PERF-14 | 6.953 | 8.087 | 145.14 | 28086 | 10 |

## Comparación de medianas

| Escenario | v7 (ms) | v8 (ms) | Cambio |
|---|---:|---:|---:|
| PERF-01 | 0.0460 | 0.0435 | -5.4% |
| PERF-02 | 0.5920 | 0.627 | +5.9% |
| PERF-03 | 6.7900 | 5.8265 | -14.2% |
| PERF-04 | 108.5485 | 90.9475 | -16.2% |
| PERF-05 | 1473.5760 | 1123.851 | -23.7% |
| PERF-06 | 7.1780 | 7.1785 | +0.0% |
| PERF-07 | 184.6470 | 169.96 | -8.0% |
| PERF-08 | 2024.1140 | 1761.493 | -13.0% |
| PERF-09 | 4.4780 | 5.0195 | +12.1% |
| PERF-10 | 8.0550 | 7.7815 | -3.4% |
| PERF-11 | 14.2315 | 15.3535 | +7.9% |
| PERF-12 | 1.9555 | 1.9615 | +0.3% |
| PERF-13 | 6.9315 | 8.0865 | +16.7% |

La nueva carga PERF-14 ejercita la selección entre 1000 empates. No tiene equivalente anterior. La mediana bajó para 100000 activos y subió en algunos escenarios, entre ellos la cartera equilibrada. Las corridas se realizaron en momentos distintos y la diferencia no permite atribuir causalidad. Las asignaciones en las cargas base se acercan a 31 objetos por activo. El tiempo por activo aumenta con el tamaño de la cartera. Estas mediciones no establecen capacidad concurrente ni latencia de una aplicación web.

[Muestras v8](benchmark-samples-v8.json) · [Muestras v7](benchmark-samples-v7.json) · [Referencia v6](benchmark-samples.json). Cada fila contiene segundos, objetos asignados y ciclos de GC. Las nuevas ejecuciones escriben tmp/perf-NN.json.
