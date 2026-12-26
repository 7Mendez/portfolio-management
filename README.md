# Portfolio Management

[Conversación con ChatGPT sobre el desarrollo del proyecto](https://chatgpt.com/share/6b2fd969-86f0-83e8-89f0-931116691789)

Biblioteca Ruby para calcular **qué acciones comprar o vender** según el valor actual de una cartera y su distribución objetivo. `Portfolio#rebalance` devuelve un plan con cantidades, importes y efectivo restante. Las posiciones originales se conservan y la aplicación decide si ejecuta las órdenes.

## Probar en local

Desde la raíz del repositorio, con Ruby 3.2.2 y Bundler 2.5.18, instala las dependencias y ejecuta el ejemplo básico.

```sh
bundle install
bundle exec ruby -Ilib examples/basic_rebalance.rb
```

El ejemplo parte de **10,000** distribuidos entre META y AAPL. El objetivo es pasar de 60/40 a 30/70.

| Activo | Posición actual | Peso actual | Objetivo | Operación | Posición final |
|---|---:|---:|---:|---|---:|
| META | 10 × 600 | 60% | 30% | Vender 5 | 5 × 600 = 3,000 |
| AAPL | 20 × 200 | 40% | 70% | Comprar 15 | 35 × 200 = 7,000 |

La venta de META aporta los 3,000 necesarios para comprar AAPL. El plan alcanza ambos objetivos y deja **0 en efectivo**.

## Simulador interactivo

```sh
bundle exec ruby -Ilib examples/interactive_rebalance.rb
```

Prueba esta cartera para ver cómo cambia el resultado cuando se permiten fracciones.

1. **Posiciones.** Escribe `1,4` para elegir AAPL y META. Ingresa 4 acciones de AAPL y 2 de META. Con los precios ficticios de 200 y 600, el total es 2,000.
2. **Objetivo.** Escribe `50` para AAPL y pulsa Enter para asignar el 50% restante a META. Revisa la distribución y confirma con Enter.
3. **Resultados.** Compara los dos planes calculados sobre las mismas posiciones.

| Indicador | Acciones enteras | Fracciones de 0.01 |
|---|---:|---:|
| AAPL | 40% | 50% |
| META | 60% | 49.8% |
| Capital invertido | 2,000.00 | 1,996.00 |
| Efectivo restante | 0.00 | 4.00 |
| Desviación total | 20 pp | 0.4 pp |

**¿Por qué el plan entero conserva las posiciones?** Para alcanzar el objetivo habría que trasladar 200 de META a AAPL. Vender una META completa liberaría 600 y alejaría a META de su objetivo. Con fracciones se pueden vender 0.34 META por 204 y comprar una AAPL por 200.

El simulador expresa la desviación en puntos porcentuales (pp). Suma las diferencias absolutas entre cada peso y su objetivo, incluido el efectivo. En el plan fraccionario, a META le faltan 0.2 pp y el efectivo representa otros 0.2 pp.

<details>
<summary>Controles, captura manual y opciones de terminal</summary>

| Paso | Entrada | Acción |
|---|---|---|
| Selección | Enter, `4` o `1,4` | Usar todos los ejemplos, una fila o varias |
| Selección | `m` | Ingresar símbolo, precio, incremento y cantidad de cada activo |
| Cantidad de ejemplo | Enter | Empezar con cero acciones |
| Objetivo | `0` o Enter | Asignar 0% o todo el porcentaje pendiente |
| Revisión | `A` | Agregar un activo con cero acciones. En el catálogo se elige por el número de la lista disponible |
| Revisión | `E` o `R` | Editar una fila o reiniciar los porcentajes |
| Resultados | `<` o `>` | Recorrer las páginas con Enter |
| Resultados | `s` o Enter | Probar otro objetivo sobre la cartera original o terminar |
| Cualquier paso | `:q` | Salir |

Al alcanzar el 100%, las filas pendientes reciben 0%. Para incorporar otro activo cuando ya asignaste todo el capital, reduce el peso de una posición y asigna el saldo a la nueva.

El catálogo compara ambas modalidades si las posiciones iniciales son enteras. Si ya tienes fracciones, muestra solo el plan fraccionario. En captura manual se respeta el incremento de cada activo.

Usa `NO_COLOR=1` para desactivar colores o `PLAIN=1` para una salida lineal. Con entrada redirigida o en modo lineal, el cálculo comienza al completar el 100% y se omite la pantalla de confirmación.

</details>

## Usar la biblioteca

Añade `lib/` a la ruta de carga de la aplicación y declara `bigdecimal`, la única dependencia de ejecución de la biblioteca. El [punto de entrada](lib/portfolio_management.rb) funciona sin Rails.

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

plan = portfolio.rebalance
plan.trades.each do |trade|
  puts [trade.side, trade.symbol, trade.quantity.to_s('F'), trade.amount.to_s('F')].join(' ')
end
# sell META 5.0 3000.0
# buy AAPL 15.0 3000.0

portfolio.update_price('META', '625.50')
updated_plan = portfolio.rebalance
```

### Contrato de entrada y salida

- `Stock` identifica el activo por símbolo y contiene su último precio. `quantity_increment` vale `1` por defecto. Usa `'0.01'` para centésimas.
- `Position` asocia un activo con una cantidad actual compatible con su incremento.
- `Portfolio` recibe un arreglo de posiciones y otro de pares `[stock, porcentaje]`. Los porcentajes deben sumar 100. Los arreglos permiten detectar símbolos duplicados.
- Los valores numéricos admiten `Integer`, `BigDecimal` o texto decimal. Se rechazan los `Float`. Las entradas inválidas generan `PortfolioManagement::ValidationError` con `code`, `field` y, cuando corresponde, `symbol`.

El resultado incluye `trades`, `remaining_cash` y `warning`. Una lista de operaciones vacía puede tener varias explicaciones.

| Aviso | Interpretación |
|---|---|
| `nil` | El plan mejora la distribución, la cartera ya está equilibrada o su valor es cero |
| `:no_improvement` | Ningún ajuste evaluado mejora la distribución inicial |
| `:insufficient_capital` | El plan base deja todo en efectivo y ningún ajuste evaluado mejora el resultado |

## Cómo se calcula el plan

1. **Valorar la cartera.** Sumar cantidad por precio actual. Incluir todos los símbolos presentes en las posiciones o en el objetivo. Un activo nuevo empieza con cero unidades y uno ausente del objetivo recibe un peso de 0%.
2. **Calcular las cantidades.** Multiplicar el valor total por cada porcentaje y redondear hacia abajo al incremento permitido. La diferencia entre la cantidad propuesta y la actual determina la compra o venta.
3. **Medir la mejora.** Sumar las diferencias monetarias absolutas frente al objetivo, incluido el efectivo. Si la propuesta reduce esa suma, conservarla con su sobrante.
4. **Evaluar un ajuste adicional.** Si la propuesta empata o empeora el resultado, probar un incremento adicional por cada activo que pueda pagarse. Aplicar como máximo uno. Puede superar el presupuesto individual. En caso de empate se elige el primer símbolo en orden lexicográfico. Si no hay mejora estricta, conservar las posiciones originales.

La búsqueda es acotada y no garantiza un óptimo global. Se supone una sola moneda, sin efectivo inicial, comisiones ni impuestos. La aplicación proporciona las cotizaciones.

## Verificación y rendimiento

```sh
bundle exec rake verify
bundle exec ruby -Ilib examples/mixed_quantity_increments.rb
bundle exec rake benchmark
```

`verify` ejecuta RSpec, contrasta los casos con la matriz de aceptación y ejecuta RuboCop. SimpleCov genera `coverage/index.html`. El [ejemplo de incrementos mixtos](examples/mixed_quantity_increments.rb) muestra por qué pueden quedar 202 en efectivo. El benchmark mide cálculos locales en carteras de distintos tamaños.

| Para revisar | Referencia |
|---|---|
| Fórmulas, restricciones y casos límite | [Reglas de negocio](docs/business-rules.md) |
| Casos esperados y trazabilidad | [Matriz de aceptación](docs/test-matrix.md) |
| Elecciones técnicas | [Decisiones de diseño](docs/design-decisions.md) |
| Mediciones y límites del benchmark | [Rendimiento](docs/performance.md) |
| Manejo de eventos desde la aplicación | [Ejemplo de logging](examples/logged_request.rb) |
| Hallazgos y correcciones | [Revisiones independientes](docs/ai/audit-findings.md) |
