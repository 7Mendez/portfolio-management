# Uso de IA durante el ejercicio

**Registro parcial.** Estos extractos literales de los mensajes visibles documentan decisiones del proyecto. Falta adjuntar la conversación completa o un enlace accesible para satisfacer DOC-07 y verificar DOC-08. Se omiten aquí las explicaciones intermedias, los ejercicios extensos, las rutas locales y los detalles del entorno.

## Comprensión y autoría

**Henry**

> Sería una hoja donde yo ponga todas las empresas, tanto las que tengo como las que quiero tener.

**Asistente**

> Lo que acabas de proponer se conoce como **unión de conjuntos (*Set Union*)**.

**Henry**

> creo que lo mejor es la B y tambien dejar la opción como preferecia si quiero tener o no acciones fraccionarias.

**Henry**, al revisar el alcance y elegir incrementos por activo sin preferencia adicional

> si la B está bien

## Tecnología y pruebas

**Henry**

> usemos ruby, usemos un efoque pragmatico orientado a objetos.

**Henry**

> Testing usemos RSpec. antes de esto crearemos una matriz de pruebas para definir cada caso de uso y prueba que debe pasar, luego el agente puede hacer pruebas que solo prueban el codigo que construyó pero no estar haciendo esto, recuerda que usamos Intent y podemos ponerlo en el validador esta matriz de pruebas para que lo revise.

**Asistente**

> La implementación debe satisfacer las pruebas previamente acordadas. Las pruebas no deberán modificarse únicamente para hacer que la implementación existente las supere.

**Henry**

> agrega rubocop tambien para tener linters y tambien haz que el enfoque sea como un modoulo de una app que puedes integrar o que en el futuro debe hacerse gemas.

## Auditorías y decisiones

Se realizaron tres revisiones independientes de los documentos antes de programar. La primera señaló ambigüedades de identidad y liquidación completa. La segunda encontró un caso donde el redondeo empeoraba el resultado. La tercera comprobó los cálculos y señaló variantes de logging y validaciones numéricas.

**Asistente**

> El reequilibrio solamente recomendará operaciones cuando estas reduzcan la desviación respecto a la distribución objetivo.

**Henry**

> la B está bien revisemos como componer los otros hallazgos

**Henry**, sobre la actualización de símbolos desconocidos

> C porq si actualizamos no tiene sentido el requilibrio si hacemos todo a nuestra manera.

**Henry**, al autorizar la implementación

> si recuerda que seguimos lo que dice Intent.

## Implementación asistida

El asistente generó las especificaciones, el código Ruby, las tareas, las mediciones y la documentación. Las reglas y los ejemplos numéricos se acordaron en conversación antes de implementar. El [registro de verificación](../design-decisions.md) incluye una prueba adicional identificada durante la medición de cobertura.

## Revisión posterior a la implementación

**Henry**

> revisa el Hallazgo 1 y 2

El asistente reprodujo errores de precisión bajo un límite externo y la aceptación de entradas malformadas. Propuso limitar los objetivos a arreglos de parejas o admitir también Hash.

**Henry**

> corrigelo va, usa la A

La corrección adoptó el contrato exclusivo de arreglos de parejas y añadió 19 regresiones antes de modificar el dominio.

## Revisión de la estrategia de redondeo

**Henry**

> entonces esas observaciones mejoremosla

**Asistente**

> ¿Apruebas el plan v8 con la opción B para proceder con las mejoras?

**Henry**

> si

La opción B limita el rescate a un incremento cuando la propuesta base no mejora la distribución. Las decisiones de desempate y las mediciones se detallan en la documentación de diseño y rendimiento.

## Cierre de la validación

**Henry**

> 1. si  **Severidad baja — Codificación de caracteres inválida.** y lo de la validacion de entradas o es el mismo?

La observación de validación correspondía al mismo problema de codificación. Se resolvió con RN23 y las pruebas ENC-01 a ENC-10.
