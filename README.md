# Portfolio Management

Biblioteca Ruby que calcula qué acciones comprar o vender para acercar una cartera a su distribución objetivo. Devuelve un plan con cantidades, importes y efectivo sobrante. Consultar el plan conserva las posiciones originales y no ejecuta órdenes.

## Ejemplos de reequilibrio

### 1. Alcanzar el objetivo sin dejar efectivo

La cartera vale **10,000**. META representa el 60% del valor y su objetivo es el 30%. Para reducir esa posición en 3,000, el plan propone vender 5 acciones a 600. Con ese importe se pueden comprar 15 acciones de AAPL a 200.

| Activo | Precio | Acciones actuales | Peso actual | Objetivo | Operación propuesta | Acciones finales | Valor final |
|---|---:|---:|---:|---:|---|---:|---:|
| META | 600 | 10 | 60% | 30% | Vender 5 | 5 | 3,000 |
| AAPL | 200 | 20 | 40% | 70% | Comprar 15 | 35 | 7,000 |

El plan alcanza la distribución 30/70 y deja **0 en efectivo**. [Ver el ejemplo en Ruby](examples/basic_rebalance.rb).

### 2. Combinar acciones enteras y fraccionarias

En este ejemplo, la cartera tiene 100 acciones de CASHCO a 100 cada una. Al venderlas, el presupuesto es de 5,000 para META y 5,000 para AAPL. META se puede comprar en centésimas y AAPL solo en unidades enteras.

| Activo | Precio | Objetivo | Operación propuesta | Valor final | Peso final |
|---|---:|---:|---|---:|---:|
| CASHCO | 100 | 0% | Vender 100 | 0 | 0% |
| META | 600 | 50% | Comprar 8.33 | 4,998 | 49.98% |
| AAPL | 300 | 50% | Comprar 16 | 4,800 | 48% |
| Efectivo | — | 0% | Conservar el sobrante | 202 | 2.02% |
| **Total** | | **100%** | | **10,000** | **100%** |

**¿Por qué quedan 202 en efectivo?** Del presupuesto de META sobran 2 y del de AAPL sobran 200. Como el plan ya mejora la distribución, conserva ambos sobrantes sin superar el presupuesto de cada activo. [Ver el ejemplo en Ruby](examples/mixed_quantity_increments.rb).

## Ejecutar en local

Ruby 3.2.2 y Bundler 2.5.18. Desde la raíz del proyecto:

```sh
bundle install
bundle exec ruby -Ilib examples/basic_rebalance.rb
bundle exec ruby -Ilib examples/mixed_quantity_increments.rb
bundle exec rake verify
```

### Probar con tus propios datos

```sh
bundle exec ruby -Ilib examples/interactive_rebalance.rb
```

En una terminal compatible, el simulador usa una pantalla temporal y restaura la anterior al salir. Para recorrer resultados largos, escribe `>` o `<` y pulsa Enter. Al revisar el objetivo, pulsa A para agregar un activo con cero acciones o R para volver a capturar los porcentajes. Con los activos de ejemplo, elige el número de la lista de disponibles o pulsa Enter para volver. Si ya asignaste el 100%, reduce primero el peso de una fila y luego asigna el saldo al nuevo activo con E. Antes de calcular, pulsa E para corregir una fila o Enter para confirmar. Con PLAIN=1 o entrada redirigida, el flujo es lineal y calcula automáticamente al completar el 100%. La barra muestra cuánto has asignado. Escribe `:q` para salir desde cualquier pregunta. Si una tabla no cabe, verás los datos agrupados por activo. Usa `NO_COLOR=1` para desactivar el color o `PLAIN=1` para leer los datos por activo sin barras ni líneas decorativas. El resumen suma las diferencias absolutas entre pesos proyectados y objetivo, incluido el efectivo, en puntos porcentuales (pp).

**Inicio rápido.** Pulsa Enter para usar AAPL, AMZN, TSLA, META y MSFT con precios ficticios. Escribe `4` para seleccionar solo META o `1,3,5` para elegir AAPL, TSLA y MSFT. Una sola captura compara operaciones enteras y fraccionarias (0.01). Si ya tienes fracciones, solo se calcula el plan fraccionario para conservar tus cantidades originales. Indica cuántas tienes de cada una o pulsa Enter para dejar la cantidad en cero. Verás el valor actual antes de elegir los porcentajes objetivo.

**Prueba ambas modalidades.** Selecciona `1,2`, ingresa 3 AAPL y 0 AMZN y asigna 50% a cada una. Con acciones enteras quedan 100 en efectivo. Con fracciones, el plan vende 1.5 AAPL y compra 3 AMZN, sin sobrante. En otros escenarios el paso de 0.01 aún puede dejar efectivo.

**Captura manual.** Escribe `m` y después el número de activos. Cuenta cada símbolo una sola vez, incluidos los que quieres incorporar. Ingresa el precio, el incremento y la cantidad actual de cada activo. Pulsa Enter en el incremento para operar con acciones enteras o escribe `0.01` para centésimas. Usa cantidad `0` si todavía no tienes acciones del activo.

Después, indica el porcentaje objetivo de cada símbolo. Escribe `30` para indicar 30% o `0` para salir de una posición. Pulsa Enter en un porcentaje para asignar todo el saldo pendiente a ese activo. Después de cada entrada verás el porcentaje pendiente. Si superas el saldo, solo se repite ese campo. Si al final falta parte del 100%, puedes corregir los porcentajes sin repetir los demás datos.

Al llegar al 100%, los activos restantes reciben 0% automáticamente. Al terminar, escribe `s` para probar otro objetivo con las mismas posiciones. Las operaciones propuestas no se acumulan. Pulsa Enter para terminar.

Los tres ejemplos muestran la cartera actual, las operaciones propuestas y la cartera proyectada. Los pesos se muestran redondeados a dos decimales. Si el valor total es cero, el peso aparece como `—`.

## Integrar en una aplicación

Añade el directorio lib a la ruta de carga o copia su contenido al lib de la aplicación. Declara bigdecimal en el proyecto anfitrión. La biblioteca no depende de Rails. Usa un único punto de entrada.

```ruby
require 'portfolio_management'

meta = PortfolioManagement::Stock.new(symbol: 'META', current_price: 600)
apple = PortfolioManagement::Stock.new(symbol: 'AAPL', current_price: 200)
portfolio = PortfolioManagement::Portfolio.new(
  positions: [
    PortfolioManagement::Position.new(stock: meta, quantity: 10),
    PortfolioManagement::Position.new(stock: apple, quantity: 20)
  ],
  target_allocation: [[meta, 30], [apple, 70]]
)

result = portfolio.rebalance
result.trades.each { |trade| p [trade.side, trade.symbol, trade.quantity, trade.amount] }
p [result.remaining_cash, result.warning]

portfolio.update_price('META', '625.50')
p portfolio.current_price('META')
p portfolio.total_value
```

### Entradas

- Usa el mismo símbolo para identificar cada activo en ambas colecciones.
- `positions` exige un Array de objetos Position.
- `target_allocation` acepta exclusivamente un Array de parejas `[Stock, peso]`. Un Hash o una pareja con elementos extra genera ValidationError. Esta forma permite detectar asignaciones duplicadas antes de crear los índices.
- Los porcentajes suman 100.
- Precios, cantidades, incrementos y pesos admiten Integer, BigDecimal y texto decimal como `'0.01'`. Los Float se rechazan. El cálculo aísla temporalmente el límite de BigDecimal y restaura el valor del llamador tanto al terminar como ante errores. No puede recuperar precisión que los datos ya hayan perdido antes de entrar.
- El incremento predeterminado es 1. Una nueva cotización se aplica al siguiente cálculo de esa cartera.

## Cómo se elige el plan

1. Sumar cantidad por precio para todas las posiciones, incluidas las que se van a vender.
2. Para cada símbolo presente en cualquiera de las dos colecciones, multiplicar el total por su peso. Si falta el objetivo, usar 0%. Si falta la posición, usar cero unidades.
3. Dividir cada presupuesto entre el costo de un incremento y tomar el cociente entero. Este es el plan base, que respeta cada presupuesto.
4. Comparar la suma de diferencias monetarias absolutas contra el objetivo, contando también el efectivo. Si el plan base reduce esa suma, se acepta y se conserva el sobrante.
5. Si el plan base empata o empeora, evaluar un incremento adicional por activo que pueda pagarse. Elegir como máximo uno, el que más reduzca la desviación. Puede sobrepasar el objetivo de esa empresa. En caso de empate gana el símbolo menor por orden lexicográfico. Si la propuesta no mejora estrictamente la distribución original, se conservan las posiciones.

Por ejemplo, si tienes una META y ambas acciones cuestan 100, con objetivo 10% META y 90% AAPL el redondeo inicial deja 100 en efectivo. El rescate propone vender META y comprar AAPL. La desviación cae de 180 a 20. Con objetivo 50/50, el intercambio empataría y se conserva META.

Si la base deja todo en efectivo y ningún rescate mejora el resultado, el aviso es `:insufficient_capital`. En los demás rechazos es `:no_improvement`. Un plan aceptado o una cartera ya equilibrada no genera aviso.

Usa UTF-8 válido o texto ASCII en codificaciones compatibles para los símbolos y valores decimales. Las entradas inválidas producen `PortfolioManagement::ValidationError` con `code`, `field` y, cuando corresponda, `symbol`. El [adaptador de eventos](examples/logged_request.rb) recibe un identificador opaco y una función que acepta JSON. En Rails se puede usar un bloque que englobe construcción y cálculo, y un destino que enrute el nivel del evento al logger de la aplicación.

## Verificación y límites

`bundle exec rake verify` ejecuta RSpec, coteja los IDs de la matriz y ejecuta RuboCop. SimpleCov genera `coverage/index.html`. Para aislar ejecución de desarrollo, usa `BUNDLE_WITHOUT=development:test bundle exec ruby -Ilib examples/basic_rebalance.rb`.

Las órdenes son estimaciones en una moneda, sin efectivo inicial, comisiones, impuestos ni búsqueda de la combinación óptima. La aplicación anfitriona proporciona cotizaciones y decide si ejecuta el plan.

- [Reglas y fórmulas](docs/business-rules.md)
- [Matriz de aceptación](docs/test-matrix.md)
- [Decisiones y evidencia de pruebas](docs/design-decisions.md)
- [Benchmark reproducible y mediciones](docs/performance.md)
- [Uso de IA y decisiones](docs/ai/README.md)
- [Conversación con el asistente · registro local parcial](docs/ai/registro-local.md)
- Conversación compartida sobre la consola y la auditoría — [Análisis de cartera](https://chatgpt.com/share/6b2fd541-d4ac-83e8-bb0d-d3a7b3deee8c) (registro parcial).
