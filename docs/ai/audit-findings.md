# Revisiones independientes

Estas son conclusiones de las revisiones y las respuestas adoptadas, en orden cronológico. Las pruebas se identifican en la [matriz](../test-matrix.md).

| Tema | Hallazgo | Decisión y evidencia |
|---|---|---|
| Identidad | Un índice podía ocultar asignaciones duplicadas o cotizaciones divergentes. | Pares validados antes de indexar, actualización por símbolo. AL-11, PF-07, RB-16 y RB-17. |
| Redondeo | Redondear todas las cantidades hacia abajo podía liquidar todo o aumentar la desviación. | Comparar también el efectivo. RB-13, RB-15 y RB-18. |
| Validación | Un límite externo de tres cifras permitía recomendar 1240 ventas con 1236 unidades. | Contexto decimal local con restauración. DEC-01 a DEC-07. |
| Forma de entrada | Ruby descartaba el tercer elemento de una pareja. | Validación antes de desestructurar. INP-01 a INP-12. |
| Rescate | Para 10/90 y una única acción disponible, conservar la cartera impedía mejorar de 180 a 20. | Evaluar un solo paso adicional bajo RN22. RB-20 a RB-24 e INV-11. |
| Simplicidad | Cinco componentes de cálculo dificultaban seguir el método. | Dos componentes internos y valoración a cargo de Portfolio. |
| Entrega | La transcripción está incompleta. | Pendientes DOC-07 y DOC-08. |

## Verificación independiente de v8

En copias temporales, 146 ejemplos y 279 controles pasaron. RuboCop revisó 26 archivos sin infracciones. Un agente independiente contrastó 10000 carteras con el cálculo de la desviación completa. Los resultados coincidieron en todos los casos, incluidos 1751 rescates.

Una segunda comprobación exploró todas las combinaciones de tres precios en {1, 2, 4}, tres cantidades en {0, 1, 2} y objetivos en múltiplos de 20% que suman 100%. Se compararon en enteros las cantidades y el efectivo, evaluando cada rescate por separado y usando símbolos Z, B, A para probar el desempate. Coincidieron los 15309 resultados, con 8223 planes base, 2625 rescates y 4461 carteras sin cambios. Las comprobaciones exploratorias se ejecutaron fuera de la suite permanente.

### Codificación de entrada · resuelto

El texto UTF-8 dañado provocaba ArgumentError en strip o al aplicar la expresión regular decimal. RN23 valida el texto antes de procesarlo. Los casos ENC-01 a ENC-10 cubren los campos, la conservación del precio anterior y un único evento WARN rebalance.rejected sin datos financieros.

La revisión funcional queda cerrada. DOC-07 y DOC-08 siguen pendientes de la transcripción íntegra y la verificación de acceso.
