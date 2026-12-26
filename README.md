# Portfolio Management

Biblioteca Ruby que calcula qué acciones comprar o vender para acercar una cartera a su distribución objetivo. Devuelve un plan con cantidades, importes y efectivo sobrante. Consultar el plan conserva las posiciones originales y no ejecuta órdenes.

## Ejemplo de reequilibrio

Con una cartera de 10,000 y un objetivo de 30% en META y 70% en AAPL, las ventas financian las compras.

| Acción | Posición inicial | Objetivo | Operación propuesta | Posición final |
|---|---:|---:|---|---:|
| META | 10 × 600 | 3,000 | Vender 5 por 3,000 | 5 |
| AAPL | 20 × 200 | 7,000 | Comprar 15 por 3,000 | 35 |

## Ejecutar en local

Ruby 3.2.2 y Bundler 2.5.18. Desde la raíz del proyecto:

```sh
bundle install
bundle exec ruby -Ilib examples/basic_rebalance.rb
bundle exec ruby -Ilib examples/mixed_quantity_increments.rb
bundle exec rake verify
```

El primer ejemplo reproduce la tabla anterior. El segundo combina acciones enteras y fraccionarias y conserva 202 en efectivo.

```text
sell META 5.0 3000.0
buy AAPL 15.0 3000.0
Cash: 0
```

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
- [Uso de IA y extractos de la conversación](docs/ai/README.md) — falta incorporar la transcripción completa para la postulación.
