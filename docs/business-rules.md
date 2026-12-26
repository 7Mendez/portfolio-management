# Reequilibrio de cartera

Plan v8 · Reglas aprobadas · [Casos de aceptación](test-matrix.md) · [Rendimiento](performance.md)

El usuario define cuánto quiere invertir en cada empresa. Portfolio calcula qué operaciones acercan sus posiciones a esa distribución con los precios disponibles. El resultado describe una simulación. La cartera original permanece intacta.

## Datos y validaciones

| ID | Regla |
|---|---|
| RN01 | Cada Stock tiene símbolo, último precio disponible e incremento de cantidad (quantity_increment). Precio e incremento deben ser finitos y positivos. Se usa una misma moneda y una sola cotización por símbolo durante el cálculo. |
| RN02 | Una Position vincula un activo con una cantidad finita, no negativa y operable. Una posición vale cantidad × precio actual. El costo histórico queda fuera del cálculo. |
| RN03 | La asignación objetivo completa usa porcentajes decimales entre 0 y 100 inclusive, con suma exacta de 100. Se rechazan valores ausentes, no finitos y distribuciones vacías. No se normalizan. |
| RN04 | Se evalúa una vez cada símbolo de la unión de posiciones y objetivos. Solo un símbolo ausente de la colección recibe cantidad o peso cero. Un valor nulo explícito es inválido. El precio de un activo nuevo se necesita para calcular la compra. |
| RN18 | Un activo por símbolo y cartera. Rechazar duplicados dentro de cada colección antes de indexar o sumar. Entre colecciones, unificar entradas equivalentes y rechazar precios o incrementos incompatibles al construir la cartera. |
| RN19 | Actualizar solo símbolos presentes en posiciones u objetivos. Si el símbolo válido no aparece en ninguna colección, rechazar la actualización con unknown_symbol sin registrar el activo ni modificar la cartera. Cada consulta usa la misma cotización para valorar, ajustar y calcular importes. Una actualización rige desde la siguiente consulta sin alterar planes previos, entradas externas ni otras carteras. |
| RN05 | Una entrada inválida detiene el cálculo sin recomendaciones parciales. El error identifica campo, motivo y símbolo cuando corresponda. |
| RN23 | Antes de procesar símbolos o texto decimal, aceptar UTF-8 válido o cadenas ASCII en codificaciones compatibles. Rechazar bytes dañados y codificaciones incompatibles mediante el error del campo. No reparar datos ni registrar la entrada. |
| RN20 | positions debe ser un Array de Position. target_allocation debe ser un Array de parejas Array de longitud dos, con un Stock y su peso. Se rechaza Hash y se valida cada pareja antes de desestructurarla. Position también exige un Stock. |
| RN21 | Las operaciones públicas de valoración, validación y reequilibrio usan precisión decimal ilimitada durante el cálculo. Al regresar o lanzar una excepción se conserva el límite BigDecimal del llamador. |

## Cálculo de referencia

Sea q la cantidad actual, p el precio, w el porcentaje objetivo y s el incremento permitido para cada símbolo.

| ID | Decisión | Cálculo verificable |
|---|---|---|
| RN06 | Valorar la cartera antes de proponer movimientos | V = suma de q × p de todas las posiciones, incluso las que se liquidarán. |
| RN07 | Asignar capital | T = V × w / 100. La cantidad teórica es T / p. |
| RN08 | Respetar el incremento | Cantidad base f = s × piso(T / (p × s)). Debe cumplirse f × p ≤ T < (f + s) × p. |
| RN17 | Exigir mejora estricta | Tras RN08, comparar la cartera actual y la candidata incluyendo efectivo. Si la desviación candidata es menor, aplicar RN09 y RN10. En empate o deterioro evaluar RN22. |
| RN22 | Rescate de un incremento | Solo si la base de RN08 no mejora, evaluar un incremento adicional por cada activo con déficit positivo y costo cubierto por el sobrante base. Elegir el que más reduce D. En empate de beneficios, elegir el símbolo menor en orden lexicográfico. Aplicar a lo sumo uno, y solo si D queda estrictamente por debajo del valor inicial. Si no, conservar la cartera y devolver efectivo cero. |
| RN09 | Recomendar operaciones | d = cantidad elegida − q. Comprar si d es positivo, vender si es negativo y omitir si es cero. Informar símbolo, dirección, cantidad absoluta e importe absoluto igual a la cantidad por p. |
| RN10 | Conservar el capital | Efectivo restante = V − valor invertido del plan elegido = ventas − compras. Debe ser no negativo. El sobrante final se informa sin reinvertirlo. |
| RN11 | Mantener independencia | Con iguales datos y precios, repetir la consulta o alterar el orden de entrada conserva los movimientos por símbolo y el efectivo. Sin cambios en entradas ni estado compartido entre usuarios. |
| RN12 | Preservar precisión | Usar cantidades y precios decimales exactos. Evitar Float y redondeos monetarios intermedios. Para contar incrementos, dividir directamente el presupuesto entre el costo de un incremento y tomar el cociente entero. Redondear para mostrar solo al final. |

### Cómo comparar las carteras

Para cantidades x y efectivo C, la desviación monetaria es D = suma de abs(x × p − T) + C. El efectivo objetivo es cero. Comparar D(q, 0) con D(f, V − suma de f × p). El capital es idéntico en ambas alternativas. Comparar importes evita dividir entre V, incluso si V es cero. En el rescate se admite exceder un presupuesto individual en menos de un incremento sin gastar más que V.

Si se descarta la propuesta base y ningún rescate mejora el resultado, informar insufficient_capital cuando todas las cantidades base son cero y existe capital y no_improvement en los demás casos. Sin aviso cuando no hay cambios propuestos o se acepta el plan. Los avisos son informativos.

### Contrato decimal de RN12

Aceptar Integer, BigDecimal finito y String decimal válida para precios, incrementos, cantidades y porcentajes. Convertir a BigDecimal sin pasar por Float. Aplicar después las restricciones de cada campo. Rechazar Float incluso si representa un entero exacto. Mantener el código de error del campo correspondiente.

Convención para cadenas: signo opcional, uno o más dígitos y parte fraccionaria opcional con punto y al menos un dígito. Sin espacios, separadores de miles ni exponentes. Los ejemplos numéricos de la matriz representan valores exactos salvo indicación explícita del tipo.

### Ejemplo de un límite exacto

Con un presupuesto de 1 y un incremento de 0.01 acciones a 3, cada incremento cuesta 0.03. Caben 33 incrementos. Se compran 0.33 acciones por 0.99 y queda 0.01. Si el presupuesto es 0.30 y el incremento cuesta 0.10, caben exactamente tres. Ambos casos protegen contra errores cerca de un límite.

### Identidad del activo (S1 aprobado)

La cartera centraliza las cotizaciones por símbolo, incluso para activos nuevos. Cantidades y objetivos referencian el mismo activo. Para detectar entradas repetidas, conservar los pares de símbolo y peso hasta validarlos. Un Hash con claves ya sobrescritas no permite recuperar duplicados.

## Supuestos de la implementación


- **S2.** La posición inicial debe ser múltiplo de su incremento. Así, la diferencia entre posición actual y final es operable incluso al liquidar.
- **S3.** Solo hay capital invertido inicialmente. El efectivo es una salida estimada. Sin posiciones y con objetivos válidos, el resultado es vacío con efectivo cero. No existe aporte inicial implícito.
- **S4.** La matriz usa porcentajes en escala 0–100, símbolos canónicos y decimales exactos. Los importes pueden incluir fracciones de centavo.

La repetición sobre la misma entrada es determinista. Recalcular sobre posiciones modificadas tras ejecutar ventas y retirar el sobrante cambia el capital de referencia. Por eso no se exige idempotencia en ese segundo escenario.

## Límites

Sin ejecución de órdenes, preferencias de usuario, optimización global del sobrante, comisiones, impuestos, conversión de moneda, posiciones cortas, datos externos ni recomendaciones basadas en rentabilidad. La biblioteca podrá integrarse en una aplicación Ruby desde su API pública. Las pruebas y herramientas de desarrollo se mantendrán fuera de las dependencias de ejecución.

## Errores y registro de eventos

| ID | Contrato |
|---|---|
| RN13 | Rechazar entradas inválidas al construir o actualizar cada objeto y validar la coherencia entre colecciones antes de recomendar operaciones. Usar PortfolioManagement::ValidationError, derivado de ArgumentError, con code, field, symbol opcional y mensaje legible. El consumidor decide cómo presentarlo y usa code para tomar decisiones. |
| RN14 | Una actualización inválida conserva el último valor válido. Un error nunca devuelve un plan vacío como sustituto del fallo. Las excepciones inesperadas se propagan con su causa y traza originales. No se reintentan automáticamente. |
| RN15 | La biblioteca permanece silenciosa. La aplicación integradora registra un único evento estructurado por solicitud, incluyendo construcción, validación y cálculo. Puede usar Rails.logger o su registrador existente. Sin dependencia de Rails, archivos de log ni configuración global en la biblioteca. |
| RN16 | Registrar solo campos permitidos. Un fallo del registrador no debe perder el resultado ni ocultar la excepción original. Aislar el manejo de ese fallo en la llamada al registrador. |

### Códigos públicos estables

| code | field | Significado |
|---|---|---|
| invalid_positions | positions | Colección distinta de Array |
| invalid_position | positions | Elemento distinto de Position |
| invalid_target_allocation | target_allocation | Colección distinta de Array, incluido Hash |
| invalid_target_entry | target_allocation | Entrada distinta de Array de longitud dos |
| invalid_stock | stock | Se requiere un Stock en la posición o en la pareja |
| unknown_symbol | symbol | Símbolo válido ajeno a las posiciones y los objetivos al actualizar una cotización |
| invalid_symbol | symbol | Identificador vacío, ausente o con codificación inválida |
| invalid_price | current_price | Precio ausente, no finito o no positivo |
| invalid_increment | quantity_increment | Incremento ausente, no finito o no positivo |
| invalid_quantity | quantity | Cantidad ausente, negativa o no finita |
| incompatible_quantity | quantity | Cantidad fuera de los incrementos admitidos |
| duplicate_target | target_allocation | Símbolo repetido en objetivos |
| duplicate_position | positions | Símbolo repetido en las posiciones |
| conflicting_stock | stock | Distintos precios o incrementos para un símbolo |
| invalid_weight | target_allocation | Peso ausente, no finito o fuera del rango |
| invalid_allocation_total | target_allocation | Distribución vacía o suma distinta de 100 |

Validar pesos individuales antes de sumar. Ejemplo de mensaje para el consumidor «MSFT requiere un precio actual mayor que cero». El símbolo solo se incluye cuando es válido y pertinente. No incluir en el mensaje el objeto completo ni el valor recibido.

### Eventos de la aplicación integradora

| Nivel | Evento | Campos adicionales permitidos |
|---|---|---|
| INFO | rebalance.completed | Ninguno. Incluye carteras equilibradas y resultados con sobrante. |
| WARN | rebalance.rejected | code y field definidos en la tabla anterior |
| ERROR | rebalance.failed | error_type con la clase de excepción inesperada |

Campos comunes permitidos: event, level, timestamp UTC, duration_ms medida con reloj monotónico y request_id opaco generado por la aplicación. No registrar identificadores de usuario o cartera, símbolos, cantidades, precios, importes, pesos, entradas, credenciales, mensajes de excepción ni trazas. No emitir eventos por activo. La política aplica al ejemplo de integración y a los eventos de reequilibrio que controla la aplicación.
