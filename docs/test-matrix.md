# Matriz de aceptación funcional

Plan v8 · Matriz aprobada y verificada · [Reglas](business-rules.md) · [Carga y rendimiento](performance.md)

Los resultados se fijan antes de escribir RSpec. Cada ID corresponde a un comportamiento observable. Probar por separado cada variante indicada en la misma fila. La ejecución inicial se documenta en [decisiones](design-decisions.md).

## Datos básicos y errores

Cada error debe detener el cálculo e identificar el dato inválido según RN05. Todos los campos ajenos a la variante son válidos. Construir NaN e infinitos como BigDecimal para aislar la validación de finitud del rechazo de Float.

| ID | Regla | Entrada o cambio | Resultado esperado |
|---|---|---|---|
| STK-01 | RN01 | META con último precio 500 | Precio consultado 500 |
| STK-02 | RN01 | Nueva cotización de META, de 500 a 600 | Siguiente consulta 600 |
| STK-03 | RN01 | Precio 0 | Error de precio |
| STK-04 | RN01 | Precio −100 | Error de precio |
| STK-05.1 | RN01 | Precio nil | Error de precio |
| STK-05.2 | RN01 | Precio NaN | Error de precio |
| STK-05.3 | RN01 | Precio +Infinity | Error de precio |
| STK-05.4 | RN01 | Precio −Infinity | Error de precio |
| STK-06.1 | RN01 | Incremento 0 | Error de incremento |
| STK-06.2 | RN01 | Incremento −1 | Error de incremento |
| STK-06.3 | RN01 | Incremento nil | Error de incremento |
| STK-06.4 | RN01 | Incremento NaN | Error de incremento |
| STK-06.5 | RN01 | Incremento +Infinity | Error de incremento |
| STK-06.6 | RN01 | Incremento −Infinity | Error de incremento |
| STK-07.1 | RN01 | Símbolo vacío | Error de símbolo |
| STK-07.2 | RN01 | Símbolo solo espacios | Error de símbolo |
| STK-07.3 | RN01 | Símbolo nil | Error de símbolo |
| POS-01 | RN02 | 10 × 500 | 5000 |
| POS-02 | RN02 | 2.5 × 200 con incremento 0.1 | 500 |
| POS-03 | RN02 | 0 × 500 | 0 |
| POS-04.1 | RN02 | Cantidad −5 | Error de cantidad |
| POS-04.2 | RN02 | Cantidad nil | Error de cantidad |
| POS-04.3 | RN02 | Cantidad NaN | Error de cantidad |
| POS-04.4 | RN02 | Cantidad +Infinity | Error de cantidad |
| POS-04.5 | RN02 | Cantidad −Infinity | Error de cantidad |
| POS-05 | RN02 | Cantidad 1.3 con incremento 0.25 | Error de compatibilidad |
| PF-01 | RN06 | 10 META a 500 | 5000 |
| PF-02 | RN06 | 10 META a 600 y 20 AAPL a 200 | 10000 |
| PF-03 | RN06 | 1.5 × 100 y 2.5 × 200, incremento 0.1 | 650 |
| PF-04 | RN06 | 10 unidades, precio 100 y luego 150 | Valor de 1000 a 1500 |
| PF-05 | RN06 | Sin posiciones | 0 |
| PF-06 | RN18 | Dos posiciones META | Error de símbolo duplicado |
| PF-07.1 | RN18 | META a 500 en posiciones y 600 en objetivos | Error de datos incompatibles |
| PF-07.2 | RN18 | META con incrementos 1 y 0.01 al mismo precio | Error de datos incompatibles |
| PF-08.1 | RN05 | Sin precio de META existente | Error con símbolo, ninguna operación parcial |
| PF-08.2 | RN05 | Sin precio de NVDA nueva con objetivo positivo | Error con símbolo, ninguna operación parcial |
| AL-01 | RN03 | 40 y 60 | Aceptar |
| AL-02 | RN03 | 100 | Aceptar |
| AL-03 | RN03 | 40 y 30 | Error por suma 70 |
| AL-04 | RN03 | 60 y 70 | Error por suma 130 |
| AL-05 | RN03 | −20 y 120 | Error de rango aunque suman 100 |
| AL-06 | RN03 | Sin objetivos | Error por distribución vacía |
| AL-07 | RN03 | 33.33, 33.33 y 33.34 | Aceptar |
| AL-08 | RN03 | 100 y 0 | Aceptar |
| AL-09 | RN03 | 99.999 con un único activo | Error sin redondear a 100 |
| AL-10.1 | RN03 | Peso nil | Error de peso |
| AL-10.2 | RN03 | Peso NaN | Error de peso |
| AL-10.3 | RN03 | Peso +Infinity | Error de peso |
| AL-10.4 | RN03 | Peso −Infinity | Error de peso |
| AL-11 | RN18 | Dos entradas META de 40 y 60 | Error duplicate_target con símbolo META y campo target_allocation aunque suman 100 |
| AL-12 | RN03 | Un peso de 101 | invalid_weight antes de validar la suma |
| AL-13 | RN03 | Un peso de −1 | invalid_weight antes de validar la suma |

## Reequilibrio desde la API pública

Cada fila es independiente. Las columnas de cantidades y porcentajes siguen el orden de los símbolos del escenario. Incremento 1 salvo indicación. C = comprar, V = vender. Cada movimiento incluye cantidad, símbolo e importe entre paréntesis. Exigir exactamente los movimientos indicados, en cualquier orden.

- **A** — META a 600, AAPL a 200.
- **B** — META a 500, AAPL a 200, MSFT a 400.
- **C** — META a 500, AAPL a 200, MSFT a 400, TSLA a 100, NVDA a 200, AMZN a 100.
- **D** — META a 600, AAPL a 300, CASHCO a 100. CASHCO es una acción ficticia que se liquida para financiar las compras.
- Un guion indica ausencia de la colección. El cero explícito también es válido.

| ID | Regla | Datos | Cantidades | Objetivos % | Operaciones esperadas | Sobrante |
|---|---|---|---|---|---|---:|
| RB-01 | RN09 | A | 5,35 | 30,70 | Ninguna | 0 |
| RB-02 | RN09 | A | 10,20 | 30,70 | V 5 META (3000), C 15 AAPL (3000) | 0 |
| RB-03 | RN09 | A | 5,35 | 60,40 | C 5 META (3000), V 15 AAPL (3000) | 0 |
| RB-04 | RN04 | B | 10,25,- | 40,40,20 | V 2 META (1000), V 5 AAPL (1000), C 5 MSFT (2000) | 0 |
| RB-05 | RN04 | B | 8,20,5 | 50,50,- | C 2 META (1000), C 5 AAPL (1000), V 5 MSFT (2000) | 0 |
| RB-06 | RN04 | C | 8,10,5,20,-,- | 40,30,-,-,20,10 | C 5 AAPL (1000), V 5 MSFT (2000), V 20 TSLA (2000), C 10 NVDA (2000), C 10 AMZN (1000) | 0 |
| RB-07 | RN09 | B | 8,30,- | 40,40,20 | V 10 AAPL (2000), C 5 MSFT (2000) | 0 |
| RB-08 | RN07 | A | 10,20 | 0,100 | V 10 META (6000), C 30 AAPL (6000) | 0 |
| RB-09 | RN06 | A | -,- | 50,50 | Ninguna | 0 |
| RB-10 | RN10 | D | -,-,100 | 50,50,- | V 100 CASHCO (10000), C 8 META (4800), C 16 AAPL (4800) | 400 |
| RB-11 | RN08 | D con paso META 0.01 | -,-,100 | 50,50,- | V 100 CASHCO (10000), C 8.33 META (4998), C 16 AAPL (4800) | 202 |
| RB-12 | RN18 | A con instancias distintas de igual símbolo y datos entre colecciones | 5,35 | 30,70 | Ninguna | 0 |

### Comparación de la desviación con efectivo

Incremento 1 para ambos activos. Exigir ausencia de aviso salvo cuando se indique explícitamente.

| ID | Regla | Entrada | Resultado esperado |
|---|---|---|---|
| RB-13 | RN17 | 1 META a 100, AAPL a 100, objetivo 50/50 | Conservar META, sin operaciones, efectivo 0 y aviso insufficient_capital |
| RB-14 | RN17 | 1 META a 100, AAPL a 100, objetivo 0/100 | Vender 1 META y comprar 1 AAPL por 100 cada una, efectivo 0 sin aviso |
| RB-15 | RN17 | 1 META a 100, AAPL a 50, objetivo 50/50 | Empate de 100 a 100. Conservar META, sin operaciones, efectivo 0 y aviso no_improvement |
| RB-18 | RN17 | 1 META a 100, AAPL a 40, objetivo 60/40 | Deterioro de 80 a 120. Conservar META, sin operaciones, efectivo 0 y aviso no_improvement |
| RB-19 | RN17 | 1 META a 100, AAPL a 60, objetivo 40/60 | Mejora de 120 a 80. Vender 1 META por 100, comprar 1 AAPL por 60, sobran 40 sin aviso |

### Cotización compartida y aislamiento

| ID | Regla | Escenario | Resultado esperado |
|---|---|---|---|
| RB-16 | RN19 | Partir de RB-12 y actualizar META a 1000 en la cartera | Valor 12000. Vender 2 META por 2000 y comprar 7 AAPL por 1400. Quedan 3 META, 42 AAPL y 600 en efectivo. |
| RB-17 | RN19 | Guardar el resultado de RB-16, volver a cotizar META a 600 y repetir | Sin movimientos ni sobrante. El plan anterior conserva importes 2000 y 1400 y efectivo 600. |
| PF-09 | RN19 | Dos carteras RB-12 con las mismas entradas. Actualizar META a 1000 solo en la primera | La segunda mantiene META a 600, valor 10000 y cero operaciones. Entradas originales intactas. |
| PF-10 | RN19 | En RB-02, intentar actualizar NVDA a 150 | ValidationError con code unknown_symbol, field symbol y símbolo NVDA. NVDA sigue ausente. Precios, cantidades y objetivos intactos. Valor 10000 y mismo plan de RB-02 al volver a consultar. |
| PF-11 | RN19 | En RB-04, actualizar MSFT de 400 a 500 antes de adquirirla | Aceptar sin crear posición. Valor 10000. Vender 2 META y 5 AAPL por 1000 cada venta, comprar 4 MSFT por 2000. Efectivo 0. |
| PF-12 | RN01 | Actualizar una cotización usando un símbolo vacío | invalid_symbol, valor previo intacto |

## Precisión y límites

| ID | Regla | Datos | Resultado esperado |
|---|---|---|---|
| PR-01 | RN08 | Cantidad teórica 8.3333, paso 1 | 8 |
| PR-02 | RN08 | 8.3333, paso 0.01 | 8.33 |
| PR-03 | RN08 | 8.3333, paso 0.001 | 8.333 |
| PR-04 | RN08 | 5, paso 1 | 5 |
| PR-05 | RN08 | 3.87, paso 0.25 | 3.75 |
| PR-06 | RN17 | Una acción a 50, objetivo 100% en otra a 100, paso 1 | Conservar la primera, sin operaciones, efectivo 0 y aviso insufficient_capital |
| PR-07 | RN08 | RB-11 | Pasos mixtos, META 8.33 y AAPL 16 |
| PR-08 | RN10 | RB-10 | Sobran 400 sin comprar otra AAPL |
| PR-09 | RN12 | 3 × 0.10 | 0.30 exactos |
| PR-10 | RN12 | Presupuesto 1, precio 3, paso 0.01 | 0.33 acciones, costo 0.99 |
| PR-11 | RN12 | Presupuesto 0.30, precio 0.10, paso 1 | 3 acciones, costo 0.30 |
| PR-12 | RN12 | Presupuesto 0.299999, precio 0.10, paso 1 | 2 acciones, costo 0.20 |

### Tipos de entrada

| ID | Regla | Entrada | Resultado esperado |
|---|---|---|---|
| NUM-01 | RN12 | Precio Integer 10 | Valor decimal exacto 10 |
| NUM-02 | RN12 | Precio BigDecimal de 0.10 por 3 unidades | Importe exacto 0.30 |
| NUM-03 | RN12 | Cadenas para precio "0.10", cantidad "2.5", incremento "0.5" y objetivo "100" | Valor 0.25, sin operaciones |
| NUM-04 | RN12 | Precio Float 10.0 | invalid_price |
| NUM-05 | RN12 | Cantidad Float 2.5 | invalid_quantity |
| NUM-06 | RN12 | Incremento Float 0.5 | invalid_increment |
| NUM-07 | RN12 | Peso Float 100.0 | invalid_weight |
| NUM-08 | RN12 | Precio en cadena "10,25" | invalid_price |
| NUM-09 | RN12 | Precio en cadena "10abc" | invalid_price |

## Invariantes y aislamiento

| ID | Regla | Escenario y comprobación independiente |
|---|---|---|
| INV-01 | RN10 | RB-11 conserva 4998 + 4800 + 202 = 10000. |
| INV-02 | RN11 | Comparar posiciones, precios y objetivos de RB-06 antes y después. Deben ser idénticos. |
| INV-03 | RN11 | Dos consultas sucesivas de RB-10 devuelven los mismos movimientos y 400. |
| INV-04 | RN11 | Aplicar externamente RB-02 sin sobrante. Con 5 META y 35 AAPL a los mismos precios, repetir devuelve cero operaciones. |
| INV-05 | RN09 | En todos los RB, cantidades e importes de operaciones estrictamente positivos. |
| INV-06 | RN10 | En todos los RB, compras ≤ ventas y la diferencia coincide con el efectivo. |
| INV-07 | RN09 | Ninguna venta supera la posición inicial. RB-05 liquida exactamente 5 MSFT. |
| INV-08 | RN11 | Invertir el orden de ambas colecciones en RB-06 conserva sus cinco movimientos y efectivo. |
| INV-09 | RN04 | En cada RB, máximo una operación por símbolo. |
| INV-10 | RN11 | Intercalar RB-02, RB-03 y RB-02 con símbolos compartidos. Cada resultado coincide con su fila. |

## Regresiones de integración v7

Cada entrada inválida produce ValidationError con el campo especificado en RN13. En DEC se usa un límite externo de tres cifras significativas y se comprueba su restauración. Las cotizaciones son de una unidad monetaria y el incremento es uno.

| ID | Regla | Escenario | Resultado esperado |
|---|---|---|---|
| INP-01 | RN20 | positions nil | invalid_positions |
| INP-02 | RN20 | positions Hash | invalid_positions |
| INP-03 | RN20 | positions con elemento nil | invalid_position |
| INP-04 | RN20 | positions contiene un Stock | invalid_position |
| INP-05 | RN20 | target_allocation nil | invalid_target_allocation |
| INP-06 | RN20 | target_allocation Hash válido en contenido | invalid_target_allocation |
| INP-07 | RN20 | Entrada nil | invalid_target_entry |
| INP-08 | RN20 | Entrada con solo un Stock | invalid_target_entry |
| INP-09 | RN20 | Entrada con Stock, 100 y dato extra | invalid_target_entry |
| INP-10 | RN20 | Pareja con activo nil | invalid_stock |
| INP-11 | RN20 | Pareja con texto en vez de Stock | invalid_stock |
| INP-12 | RN20 | Position con activo nil | invalid_stock |
| DEC-01 | RN21 | Valor de posición de 1234 unidades | 1234 |
| DEC-02 | RN21 | Valor total con 1236 unidades | 1236 |
| DEC-03 | RN21 | Pasar 1234 unidades de A a B | Venta y compra de 1234, efectivo cero |
| DEC-04 | RN21 | Pasar 1236 unidades de A a B | Venta y compra de 1236, efectivo cero |
| DEC-05 | RN21 | Objetivo único 99.999 | invalid_allocation_total |
| DEC-06 | RN21 | Dos objetivos de 50.01 | invalid_allocation_total |
| DEC-07 | RN21 | Objetivos 33.33, 33.33 y 33.34 | Aceptar sin cambiar el límite |

## Rescate de un incremento

En todos los casos se posee 1 META a 100 y las demás cantidades son cero. Los porcentajes siguen el orden META, AAPL, MSFT. Paso 1 salvo indicación. Todo rescate aceptado se devuelve sin aviso.

| ID | Regla | Escenario | Resultado esperado |
|---|---|---|---|
| RB-20 | RN22 | AAPL a 100. Objetivos 10/90 | Vender 1 META por 100 y comprar 1 AAPL por 100. D baja de 180 a 20. Efectivo 0. |
| RB-21 | RN22 | AAPL y MSFT a 80. Objetivos 0/50/50 | Vender META, comprar 1 AAPL por 80 por desempate. Efectivo 20. |
| RB-22 | RN22 | AAPL a 40 y MSFT a 60. Objetivos 40/45/15 | La base empata. META cuesta más que el sobrante. Vender META, comprar 1 AAPL por 40 y 1 MSFT por 60. Efectivo 0. |
| RB-23 | RN22 | AAPL a 160 con paso 0.5. Objetivos 30/70 | Vender META, comprar 0.5 AAPL por 80. Efectivo 20. |
| RB-24 | RN22 | AAPL y MSFT a 40. Objetivos 30/35/35 | Vender META, comprar solo 1 AAPL por 40. Quedan 60 aun pudiendo comprar MSFT. |
| INV-11 | RN22 | Invertir entradas de RB-21 | Mismo plan, gana AAPL con cualquier orden. |

RB-10 sigue dejando 400 porque la base ya mejora. RB-13 conserva la cartera si incluso el mejor rescate empata.

## Validación de codificación

Para ENC-01 a ENC-07 usar un byte FF marcado como UTF-8. Se espera ValidationError, sin incluir el texto rechazado en los eventos.

| ID | Regla | Entrada | Resultado esperado |
|---|---|---|---|
| ENC-01 | RN23 | Símbolo al crear Stock | invalid_symbol |
| ENC-02 | RN23 | Símbolo al consultar | invalid_symbol |
| ENC-03 | RN23 | Símbolo al actualizar | invalid_symbol y precio intacto |
| ENC-04 | RN23 | Precio al actualizar con el adaptador | invalid_price, precio intacto y único WARN rebalance.rejected sin datos del activo |
| ENC-05 | RN23 | Incremento | invalid_increment |
| ENC-06 | RN23 | Cantidad | invalid_quantity |
| ENC-07 | RN23 | Peso | invalid_weight |
| ENC-08 | RN23 | Precio UTF-16LE | invalid_price |
| ENC-09 | RN23 | Símbolo binario con FF | invalid_symbol |
| ENC-10 | RN23 | Símbolo UTF-8 válido y precio US-ASCII | Conservar símbolo y valor decimal |

## Trazabilidad de variantes

Usar case_id para cada escenario y registrar aparte las parejas de controles compartidos, sin exigir un ejemplo independiente por pareja. Un ID con sufijo decimal corresponde a un ejemplo independiente. La referencia a una familia como PF-08 incluye todas sus filas y el ID padre por sí solo no acredita ninguna variante. Las referencias por rango incluyen ambos extremos.

ERR-01 a ERR-04 son comprobaciones compartidas sobre cada caso referenciado. Registrar cada pareja como ID de control y caso concreto, por ejemplo ERR-01/STK-05.2. Aplicar el mismo criterio a INV-05, INV-06, INV-07 e INV-09 para cada RB-01 a RB-24. Estas comprobaciones pueden convivir en el ejemplo base. Para cada error verificar el código y campo públicos de RN13. Ningún importe calculado por la implementación sirve como oráculo.

El validador comparará los IDs y parejas esperados con los ejemplos realmente ejecutados. Reportar faltantes, desconocidos, duplicados, fallos, omisiones y pendientes. Revisar las expectativas de cada variante aunque coincidan los IDs. DOC se verifica mediante evidencias de entrega, fuera del conteo de RSpec.

## Contrato de revisión

1. Aprobar esta matriz antes de implementar. Identificar las especificaciones RSpec por ID y comprobar tanto IDs faltantes como pruebas pendientes. Un ejemplo puede cubrir más de una fila si demuestra cada expectativa.
2. Registrar el fallo inicial por comportamiento ausente y después la ejecución satisfactoria. Un error de carga por sí solo no demuestra la sensibilidad de una prueba.
3. Usar cifras literales de estas tablas. Los helpers preparan entradas, nunca llaman al código de producción para calcular expectativas. Revisar manualmente dirección, importe, cantidad y efectivo.
4. Si una expectativa resulta errónea, registrar la justificación y aprobar primero el cambio de matriz. Revisar cobertura de líneas y ramas con SimpleCov por separado.
5. Verificar los criterios NFR del [protocolo de rendimiento](performance.md). Guardar resultados reales, casos omitidos y limitaciones.

## Errores y observabilidad

Verificar el contrato público de errores en RSpec. Para LOG-02 a LOG-06, probar el ejemplo de integración con un registrador en memoria y una solicitud por escenario. La biblioteca no necesita un registrador. Inspeccionar el evento serializado completo.

| ID | Regla | Escenario | Resultado esperado |
|---|---|---|---|
| ERR-01 | RN13 | STK-03 a STK-07 y PF-08 | ValidationError con invalid_price/current_price, invalid_increment/quantity_increment o invalid_symbol/symbol según el campo. PF-08 identifica el símbolo afectado. |
| ERR-02 | RN13 | POS-04 y POS-05 | invalid_quantity o incompatible_quantity respectivamente, field quantity y símbolo. |
| ERR-03 | RN13 | PF-06 y PF-07 | duplicate_position/positions y conflicting_stock/stock respectivamente, con símbolo. |
| ERR-04 | RN13 | AL-03 a AL-06, AL-09, AL-10, AL-12 y AL-13 | invalid_weight para AL-05, AL-10, AL-12 y AL-13, invalid_allocation_total para el resto. Campo target_allocation. |
| ERR-05 | RN14 | Intentar cambiar el precio de 500 a 0 | Error invalid_price. El precio previo sigue siendo 500. |
| ERR-06 | RN14 | Provocar una excepción inesperada durante el cálculo | Se propaga la misma excepción con su traza. Sin plan parcial, reclasificación ni segundo intento. |
| LOG-01.1 | RN15 | RB-02 sin logger | Sin salida estándar ni de error. Se conserva el resultado o excepción esperada. |
| LOG-01.2 | RN15 | PF-08.1 sin logger | Sin salida estándar ni de error. Se conserva el resultado o excepción esperada. |
| LOG-01.3 | RN15 | PF-08.2 sin logger | Sin salida estándar ni de error. Se conserva el resultado o excepción esperada. |
| LOG-02.1 | RN15 | RB-01 | Un INFO rebalance.completed por solicitud, incluso con cero movimientos o efectivo restante. |
| LOG-02.2 | RN15 | RB-06 | Un INFO rebalance.completed por solicitud, incluso con cero movimientos o efectivo restante. |
| LOG-02.3 | RN15 | RB-10 | Un INFO rebalance.completed por solicitud, incluso con cero movimientos o efectivo restante. |
| LOG-03.1 | RN15 | PF-08.1 | Un WARN rebalance.rejected con invalid_price y current_price. Sin evento de éxito. |
| LOG-03.2 | RN15 | PF-08.2 | Un WARN rebalance.rejected con invalid_price y current_price. Sin evento de éxito. |
| LOG-04 | RN15 | ERR-06 con RuntimeError | Un ERROR rebalance.failed con error_type RuntimeError. La excepción original llega al consumidor. |
| LOG-05.1 | RN16 | LOG-02.1 con datos sensibles de prueba | Solo claves permitidas por nivel, duración no negativa, fecha UTC y correlación opaca. Ningún dato sensible en claves o valores. |
| LOG-05.2 | RN16 | LOG-02.2 con datos sensibles de prueba | Solo claves permitidas por nivel, duración no negativa, fecha UTC y correlación opaca. Ningún dato sensible en claves o valores. |
| LOG-05.3 | RN16 | LOG-02.3 con datos sensibles de prueba | Solo claves permitidas por nivel, duración no negativa, fecha UTC y correlación opaca. Ningún dato sensible en claves o valores. |
| LOG-05.4 | RN16 | LOG-03.1 con datos sensibles de prueba | Solo claves permitidas por nivel, duración no negativa, fecha UTC y correlación opaca. Ningún dato sensible en claves o valores. |
| LOG-05.5 | RN16 | LOG-03.2 con datos sensibles de prueba | Solo claves permitidas por nivel, duración no negativa, fecha UTC y correlación opaca. Ningún dato sensible en claves o valores. |
| LOG-05.6 | RN16 | LOG-04 con datos sensibles de prueba | Solo claves permitidas por nivel, duración no negativa, fecha UTC y correlación opaca. Ningún dato sensible en claves o valores. |
| LOG-06.1 | RN16 | Fallo del registrador en RB-02 | RB-02 conserva su plan. Sin duplicar el cálculo. |
| LOG-06.2 | RN16 | Fallo del registrador en ERR-06 | ERR-06 conserva su excepción original. Sin duplicar el cálculo. |


## Criterios de entrega

DOC-01 a DOC-06 tienen evidencia local. DOC-07 y DOC-08 requieren la conversación completa antes de la entrega. Revisar desde una copia limpia con los permisos del evaluador.

| ID | Evidencia | Comprobación |
|---|---|---|
| DOC-01 | README | Reproducir instalación, pruebas y análisis estático con las versiones indicadas. |
| DOC-02 | Ejemplo de integración | Ejecutar desde la API pública y contrastar importes, cantidades y efectivo con RB-02. |
| DOC-03 | Explicación matemática | Reproducir a mano RB-11 y la comparación de desviaciones de RB-18. |
| DOC-04 | Alcance | Indicar supuestos, restricciones del redondeo, precios y tratamiento del efectivo. |
| DOC-05 | Decisiones de diseño | Explicar identidad por símbolo, precisión, aislamiento y límites de la biblioteca. |
| DOC-06 | Resultados de rendimiento | Registrar entorno, muestras, mediciones y escenarios pendientes según performance.md. |
| DOC-07 | docs/llm-conversation.md o enlace compartido accesible | Incluir los intercambios visibles de usuario y asistente sobre el ejercicio hasta el cierre, incluidas revisiones y uso de agentes. Identificar omisiones por privacidad, retirar secretos y no inventar mensajes. Un resumen aislado es insuficiente. |
| DOC-08 | Enlace desde el README | Verificar que abre la conversación completa sin depender de la sesión personal del autor. Revisar privacidad antes de publicar. |

## Ejemplos de consola

| ID | Escenario | Resultado esperado |
|---|---|---|
| CLI-01 | META 10 a 600 y AAPL 20 a 200, objetivo 30/70 | Mostrar pesos iniciales y finales, venta de 5, compra de 15 y efectivo cero. |
| CLI-02 | Salida de CASHCO y entrada de META y AAPL con incrementos distintos | Mostrar 8.33 y 16 acciones finales y 202 de efectivo (2.02%). |
| CLI-03 | Captura interactiva con precio inválido, símbolo repetido y objetivo incompleto | Permitir corregir y obtener el mismo plan que en CLI-01. |
| CLI-04 | Cartera equilibrada con un activo | Mostrar la posición sin proponer órdenes. |
| CLI-05 | Entrada interrumpida | Terminar sin calcular un plan parcial. |
| CLI-06 | Todas las cantidades en cero | Indicar que no hay capital y mostrar pesos indefinidos. |
| CLI-07 | Cambiar de 30/70 a 60/40 sobre las posiciones de CLI-01 | Mostrar dos planes sin recapturar posiciones. El segundo no propone operaciones. |
| CLI-08 | Asignar 40%, 50% y 10%, con un intento de 11% al final | Mostrar 60%, 10% y 0% pendientes. Repetir solo el último campo si supera el saldo. |
| CLI-09 | Enter para cinco activos de ejemplo, 10 AAPL y el resto vacío, objetivo 50% AAPL y 50% AMZN | Sin capturar precios, mostrar 2,000 de capital y proponer vender 5 AAPL y comprar 10 AMZN. |
| CLI-10 | Salir con :q desde una pregunta | Terminar sin emitir órdenes ni secuencias ANSI en salida redirigida. |
| CLI-11 | Simular una terminal de 40 columnas | Presentar los datos por activo sin perder cantidades ni importes. |
| CLI-12 | Elegir 1,2,3 como activos precargados | Pedir solo cantidades y objetivos de AAPL, AMZN y TSLA. |
| CLI-13 | Elegir 2,2 y luego 2,4 | Rechazar duplicados y usar AMZN y META con precios precargados. |
| CLI-14 | 3 AAPL y 0 AMZN, objetivo 50/50 | En enteras quedan 100. En centésimas vender 1.5 AAPL y comprar 3 AMZN deja 0. |
| CLI-15 | Ingresar 1.005 y luego 1.25 AAPL en centésimas | Rechazar la primera cantidad y valorar la segunda en 250. |
| CLI-16 | 2 AAPL y 1 AMZN al 50/50 en una captura | Enteras dejan 100. Fraccionarias venden 0.75 AAPL y compran 1.5 AMZN, sin efectivo. |
| CLI-17 | AAPL 50% y Enter en AMZN | Asignar el 50% restante a AMZN y calcular el plan. |
| CLI-18 | 4 AAPL y 2 META antes de introducir objetivos | Ver 800 (40%) y 1200 (60%) antes de la primera pregunta de distribución. |
| CLI-19 | 4 AAPL y 2 META con objetivo 50/50 | Distinguir el desequilibrio sin mejora en enteras del plan disponible en fracciones. |
| CLI-20 | Tabla en 80 columnas | Título con dos espacios y tabla con cuatro, separados por una línea vacía. |
| CLI-21 | Selección 4 | Preguntar solo por META. |
| CLI-22 | Objetivo 100% al primer activo | Omitir preguntas agotado el saldo y mostrar cero para los demás. |
| CLI-23 | Finalizar con Enter | Mostrar solo la pregunta para probar otro objetivo y salir sin menú. |
| CLI-24 | Corregir un objetivo incompleto | Conservar las filas que no se editan. |
| CLI-25 | 4 AAPL y 2 META al 50% | Desviación de 20 y 0.4 pp, efectivo de 0 y 4. |
| CLI-26 | Inicio a 60 columnas | Identificar empresa y precio, con espacio entre la tabla, los atajos y la selección. |
| DOC-09 | Terminal interactiva | Recorrer tres pantallas, editar 50/50 a 40/60 antes de calcular, comprobar una barra y resultados editados. |
| DOC-10 | Terminal de 24 filas | Aislar la sesión, paginar resultados, volver y restaurar la terminal al salir. |
| DOC-11 | Terminal interactiva | Intercalar flechas, rueda, clics SGR y X10 entre dígitos. Conservar cantidad, borrado y salida con Ctrl+C. |
| DOC-12 | AAPL 4, META 2 al 50/50, terminal 76 × 40 | Ver las dos operaciones y la comparación en una pantalla. A 24 filas, mantener títulos y datos juntos. |
| DOC-13 | Objetivos 25/25 para AAPL y META | Rechazar 0 y seleccionar TSLA con el índice 2 de la lista disponible (1 AMZN, 2 TSLA, 3 MSFT), con cero unidades, asignar el 50% pendiente y comprobar compra de 4 TSLA sobre 2,000. Reiniciar solo porcentajes. |

## Validación de la matriz

| ID | Alteración | Resultado esperado |
|---|---|---|
| MAT-01 | Retirar INV-05 | Rechazar la matriz e identificar el control faltante. |
| MAT-02 | Repetir ERR-01 | Rechazar la matriz e identificar el control duplicado. |
| CLI-27 | Letras en selección, cantidad y porcentaje | Repetir el campo, aceptar la corrección y calcular. |
| CLI-28 | Letras en número de activos, precio, incremento, cantidad y fila | Continuar sin perder los datos de la captura manual. |
| DOC-14 | Terminal US-ASCII, agregar activo | Probar a, q, Q y ñ antes del índice 2 y comprobar la compra de TSLA. |
