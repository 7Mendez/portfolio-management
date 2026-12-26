# Decisiones de implementación

## Qué puede cambiar y qué se conserva

Stock y Position son valores inmutables. Portfolio guarda cantidades y objetivos por símbolo, y reemplaza su índice de cotizaciones al actualizar un precio. Esto hace que cada consulta conserve una referencia coherente y que dos usuarios compartan entradas sin compartir actualizaciones. Una actualización copia el índice completo en tiempo lineal. Para cotizaciones masivas convendría incorporar actualizaciones por lote. Las escrituras simultáneas sobre una misma instancia requieren coordinación externa.

El incremento de cantidad es un dato. Para enteros y fracciones basta la misma división entera. No necesitamos dos algoritmos de redondeo. BigDecimal evita introducir aproximaciones binarias en los importes. Decimal.exact usa BigDecimal.save_limit para aislar el cálculo del límite decimal de la aplicación anfitriona.

## Ejemplos que explican el redondeo

En RB-11 se liquidan 100 CASHCO a 100. Cada presupuesto es 5000. Para META caben 833 pasos de 0.01 a 6 por paso, es decir 8.33 acciones por 4998. Para AAPL caben 16 pasos de 300 por 4800. Restan 202. La desviación pasa de 20000 a 404, sumando 2 y 200 de déficit más 202 de efectivo.

En RB-18, tener 100 en META frente a objetivos 60 y 40 genera una desviación de 80. Una compra de AAPL por 40 tras vender META dejaría 60 en efectivo y una desviación de 120. Se descarta el plan. En v8, el efectivo de 60 no alcanza para otra META y AAPL ya cubre exactamente su presupuesto. Ningún incremento adicional reduce la desviación.

## Evidencia local del plan v6

- La matriz precedió al dominio. Con una interfaz mínima que lanzaba NotImplementedError, RSpec ejecutó 120 ejemplos y registró 120 fallos (semilla 41342).
- Tras implementar, 120 ejemplos pasaron. El validador inicialmente falló al leer Markdown en US-ASCII. La lectura explícita UTF-8 permitió verificar 233 controles.
- SimpleCov identificó una rama pendiente en la actualización con clave vacía. Se agregó PF-12 como prueba adicional sin modificar expectativas previas. Verificación final con semilla 15553, 121 ejemplos y cero fallos, 121 IDs simples y 113 parejas de comprobación. SimpleCov registró 170/170 líneas ejecutables y 34/34 ramas del código medido. RuboCop analizó 28 archivos sin infracciones.
- La configuración de RuboCop permite agrupar hasta cinco expectativas y diez líneas por escenario de aceptación. Reconoce check_error como expectativa compartida. No se desactivaron controles del dominio.
- Se comprobó RB-02 en un proceso independiente sin cargar RSpec, Rake, RuboCop ni SimpleCov. Los escenarios de rendimiento tienen su propio protocolo.

Las comprobaciones de IDs detectan omisiones, duplicados y casos desconocidos. La revisión de los valores esperados sigue siendo necesaria. La cobertura indica qué caminos se ejecutaron, no demuestra por sí sola que el cálculo sea correcto.

## Regresiones del plan v7

Antes de corregir el dominio, las 19 pruebas nuevas fallaron con semilla 6740. Con tres cifras significativas se recomendaba vender 1240 unidades de una posición de 1236. También se aceptaban pesos que sumaban 100.02 y se descartaba el tercer elemento de una asignación malformada.

La validación comprueba las colecciones antes de recorrerlas y cada pareja antes de desestructurarla. Las operaciones públicas protegen la aritmética decimal durante el cálculo y restauran el límite anterior. La protección no cambia la configuración fuera de ese ámbito.

Verificación local con semilla 2730: 140 ejemplos aprobados y 253 controles de matriz, 183/183 líneas y 46/46 ramas, sin infracciones en 29 archivos. El ejemplo básico se ejecutó excluyendo development y test. Como comprobación adicional se compararon 1000 carteras sintéticas con semilla 2026 bajo límites 0, 1, 3 y 6. Se obtuvieron valores y planes idénticos y cada ejecución conservó el límite original.

## Rescate de un incremento en v8

Portfolio calcula el valor con una instantánea de precios. AllocationOptimizer decide cantidades y RebalancePortfolio genera únicamente las diferencias netas. Los cuatro cálculos de una sola expresión antes distribuidos en módulos propios quedan integrados en estos objetos.

Con capital constante y peso objetivo del efectivo igual a cero, los excesos y déficits se compensan. La desviación absoluta total equivale al doble de la suma de déficits positivos. El plan base siempre redondea hacia abajo, por lo que su déficit total es su efectivo sobrante. Un paso adicional cuesta más que el déficit restante del activo y lo elimina. Así, entre los pasos financiables, el mayor déficit equivale a la mayor reducción de desviación. El desempate lexicográfico hace que el orden de entrada sea irrelevante.

Ejemplo RB-22. Con 100 en META y objetivos 40, 45 y 15, el déficit actual es 60. El plan base compra una AAPL por 40 y deja 60. Los déficits son 40 para META, 5 para AAPL y 15 para MSFT. META cuesta 100 y queda descartada. Comprar MSFT por 60 reduce el déficit total a 45 y la desviación de 120 a 90. El rescate termina tras ese paso. No busca un óptimo global.

En la fase Red fallaron los seis ejemplos añadidos. Tras implementar se verificaron 146 ejemplos, 279 controles, 191 líneas y 52 ramas cubiertas, sin infracciones de RuboCop en 26 archivos. Como contraste exploratorio, un cálculo independiente en enteros evaluó cada candidato completo sobre 5000 carteras, semilla 82026 y límites de precisión 0, 1, 3 y 6. Coincidieron los 3119 planes base, 741 rescates y 1140 carteras sin cambios. Esta comprobación exploratoria no forma parte de RSpec.

## Cierre de la revisión de codificación

Se añadió RN23 y se probaron diez entradas antes de cambiar la validación. Nueve fallaron y la entrada válida de control pasó. La verificación posterior con semilla 22098 confirmó 156 ejemplos, 289 controles de matriz, 196/196 líneas y 50/50 ramas. RuboCop revisó 27 archivos sin infracciones. El cambio afecta a la validación de entradas, sin cambios en la selección de operaciones.
