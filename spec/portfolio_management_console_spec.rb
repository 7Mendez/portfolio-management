# frozen_string_literal: true

require 'open3'

RSpec.describe PortfolioManagement do
  def run_example(name, input = '', width: 80)
    output, error, result = Open3.capture3({ 'COLUMNS' => width.to_s }, RbConfig.ruby, '-Ilib',
                                           "examples/#{name}.rb", stdin_data: input)
    raise error unless result.success?

    output.force_encoding('UTF-8').squeeze(' ')
  end

  it 'shows the initial weights, trades and projection', case_id: 'CLI-01' do
    output = run_example('basic_rebalance')
    expect(output).to include('META | 600 | 10 | 6000 | 60% | 30%', 'META | Vender | 5 | 3000',
                              'AAPL | Comprar | 15 | 3000', 'AAPL | 35 | 7000 | 70% | 70%', 'Efectivo restante: 0')
  end

  it 'includes residual cash in the projection', case_id: 'CLI-02' do
    expect(run_example('mixed_quantity_increments')).to include('META | 8.33 | 4998', 'AAPL | 16 | 4800',
                                                                'Efectivo | — | 202 | 2.02%')
  end

  it 'keeps holdings while correcting user input', case_id: 'CLI-03' do
    input = "m\n2\nmeta\n0\n600\n\n10\nMETA\nAAPL\n200\n\n20\n30\n60\n2\n70\n"
    output = run_example('interactive_rebalance', input)
    expect(output).to include('Dato inválido', 'sin repetir', 'Debe ser 100%', 'META | Vender | 5 | 3000',
                              'AAPL | Comprar | 15 | 3000')
  end

  it 'shows a balanced holding without orders', case_id: 'CLI-04' do
    output = run_example('interactive_rebalance', "m\n1\nABC\n10\n0.01\n0.25\n100\n")
    expect(output).to include('Cartera equilibrada', 'Sin operaciones', 'ABC | 0.25 | 2.5 | 100%')
    expect(output).not_to include('Comprar', 'Vender')
  end

  it 'cancels incomplete input', case_id: 'CLI-05' do
    output = run_example('interactive_rebalance', "m\n2\nMETA\n")
    expect(output).to include('Captura cancelada')
    expect(output).not_to include('Cartera proyectada')
  end

  it 'distinguishes zero capital from balanced holdings', case_id: 'CLI-06' do
    output = run_example('interactive_rebalance', "m\n1\nMETA\n10\n\n0\n100\n")
    expect(output).to include('Sin capital', 'META | 0 | 0 | — | 100%')
    expect(output).not_to include('coincide con el objetivo')
  end

  it 'recalculates from the original holdings when targets change', case_id: 'CLI-07' do
    input = "m\n2\nMETA\n600\n\n10\nAAPL\n200\n\n20\n30\n70\ns\n60\n40\nn\n"
    output = run_example('interactive_rebalance', input)
    expect(output.scan('Cartera proyectada').size).to eq(2)
    expect(output).to include('META | Vender | 5', 'META | 10 | 6000 | 60%', 'Sin operaciones')
    expect(output.scan('Precio actual').size).to eq(2)
  end

  it 'tracks the unallocated percentage and retries only the excess', case_id: 'CLI-08' do
    input = "m\n3\nAAPL\n100\n\n10\nAMZN\n100\n\n0\nTSLA\n100\n\n0\n40\n50\n11\n10\nn\n"
    output = run_example('interactive_rebalance', input)
    expect(output.scan(/Por asignar: (\d+)%/).flatten).to eq(%w[60 10 0])
    expect(output.scan('TSLA (%)').size).to eq(2)
    expect(output).to include('Cartera proyectada')
  end

  it 'offers five sample stocks and collects quantities before targets', case_id: 'CLI-09' do
    input = ['', 10, '', '', '', '', 50, 50, 'n'].join("\n")
    output = run_example('interactive_rebalance', input)
    expect(output).to include('AAPL | Vender | 5 | 1000', 'AMZN | Comprar | 10 | 1000', 'Valor actual: 2000')
    expect(output.scan('¿Cuántas acciones').size).to eq(5)
    expect(output).not_to include('Precio actual (> 0)')
  end

  it 'exits cleanly without color escapes in pipes', case_id: 'CLI-10' do
    output = run_example('interactive_rebalance', "\n\n2\n:q\n")
    expect(output).to include('Sesión finalizada')
    expect(output).not_to include("\e[", 'Operaciones propuestas')
  end

  it 'stacks wide tables on narrow consoles', case_id: 'CLI-11' do
    output = run_example('basic_rebalance', width: 40)
    expect(output).to include("META\n Precio: 600", 'Acciones: 35', 'Valor: 7000')
    expect(output.lines.map { |line| line.chomp.size }.max).to be <= 40
  end

  it 'uses three quotes without manual setup', case_id: 'CLI-12' do
    output = run_example('interactive_rebalance', "1,2,3\n10\n0\n0\n40\n50\n10\nn\n")
    expect(output.scan(/acciones de (\w+) tienes/).flatten).to eq(%w[AAPL AMZN TSLA])
    expect(output).to include('Valor actual: 2000', 'Cartera proyectada')
    expect(output).not_to include('Precio actual', 'Símbolo del activo', 'Incremento')
  end

  it 'accepts distinct preset indices', case_id: 'CLI-13' do
    output = run_example('interactive_rebalance', "2,2\n2,4\n1\n1\n50\n50\nn\n")
    expect(output.scan(/acciones de (\w+) tienes/).flatten).to eq(%w[AMZN META])
    expect(output).to include('sin repetir', 'Valor actual: 700')
  end

  it 'compares whole and fractional trades for identical holdings', case_id: 'CLI-14' do
    output = run_example('interactive_rebalance', "1,2\n3\n0\n50\n50\nn\n")
    expect(output).to include('Efectivo restante: 100')
    expect(output).to include('AAPL | Vender | 1.5 | 300', 'AMZN | Comprar | 3 | 300', 'Efectivo restante: 0')
  end

  it 'validates fractional holdings in hundredths', case_id: 'CLI-15' do
    output = run_example('interactive_rebalance', "1\n1.005\n1.25\n100\nn\n")
    expect(output).to include('Dato inválido', 'Valor actual: 250', 'Sin operaciones')
  end

  it 'shows both alternatives after one allocation', case_id: 'CLI-16' do
    output = run_example('interactive_rebalance', "1,2\n2\n1\n50\n50\nn\n")
    expect(output.scan('Distribución actual').size).to eq(1)
    expect(output.scan(/Efectivo restante: (\d+)/).flatten).to eq(%w[100 0])
    expect(output).to include('AAPL | Vender | 0.75 | 150', 'AMZN | Comprar | 1.5 | 150')
    expect(output).not_to include('Modalidad')
  end

  it 'assigns the remaining percentage on Enter', case_id: 'CLI-17' do
    output = run_example('interactive_rebalance', "1,2\n2\n1\n50\n\nn\n")
    expect(output).to include('AMZN (%) [Enter = 50%]', 'Por asignar: 0%', 'AMZN | 20% | 50% | 40% | 50%')
  end

  it 'shows current weights before requesting targets', case_id: 'CLI-18' do
    output = run_example('interactive_rebalance', "1,4\n4\n2\n:q\n")
    preview, prompt = output.split('02 / 03', 2)
    expect(preview).to include('Valor actual: 2000', 'AAPL | 200 | 4 | 800 | 40%', 'META | 600 | 2 | 1200 | 60%')
    expect(prompt).to include('AAPL (%)')
  end

  it 'distinguishes a constrained plan from a balanced portfolio', case_id: 'CLI-19' do
    output = run_example('interactive_rebalance', "1,4\n4\n2\n50\n\nn\n")
    whole, fractional = output.split('B · Fraccionarias')
    expect(whole).to include('Reequilibrio limitado', 'La cartera sigue desequilibrada', 'Se conservan las posiciones')
    expect(whole).not_to include('Cartera equilibrada')
    expect(fractional).to include('Reequilibrio disponible', 'Efectivo restante: 4')
  end

  it 'indents the entire table under its title', case_id: 'CLI-20' do
    output = IO.popen({ 'COLUMNS' => '80' }, [RbConfig.ruby, '-Ilib', 'examples/basic_rebalance.rb'], &:read)
    lines = output.lines
    start = lines.index("  Cartera actual\n")
    expect(lines[start + 1]).to eq("\n")
    expect(lines.slice(start + 2, 4)).to all(start_with('    '))
  end

  it 'selects a single row', case_id: 'CLI-21' do
    output = run_example('interactive_rebalance', "4\n2\n\nq\n")
    expect(output.scan(/acciones de (\w+) tienes/).flatten).to eq(%w[META])
  end

  it 'stops prompting at 100 percent', case_id: 'CLI-22' do
    output = run_example('interactive_rebalance', "1,2\n1\n0\n100\nq\n")
    expect(output).not_to include('AMZN (%)')
    expect(output).to include('AMZN | 0% | 0% | 0% | 0%')
  end

  it 'exits on Enter without a numbered menu', case_id: 'CLI-23' do
    output = run_example('interactive_rebalance', "4\n1\n100\n\n")
    expect(output).to include('¿Probar otro objetivo?', 'Sesión finalizada')
    expect(output).not_to include('[1] Objetivo', '[2] Cantidades', '[3] Detalle', '[4] Nueva cartera')
  end

  it 'corrects a single target', case_id: 'CLI-24' do
    output = run_example('interactive_rebalance', "1,2\n2\n1\n50\n40\n2\n\nq\n")
    expect(output.scan('AAPL (%)').size).to eq(1)
    expect(output).to include('AMZN | 20% | 50% | 40% | 50%')
  end

  it 'includes cash in the allocation distance', case_id: 'CLI-25' do
    output = run_example('interactive_rebalance', "1,4\n4\n2\n50\n\nq\n")
    expect(output).to include('Desviación | 20 pp | 0.4 pp', 'Efectivo | 0.00 | 4.00')
  end

  it 'separates the quote table from the selector', case_id: 'CLI-26' do
    output = run_example('interactive_rebalance', ":q\n", width: 60)
    expect(output).to include('Activo | Empresa | Precio', '4 | META | Meta | 600.00')
    expect(output).to include("400.00\n\n", "\n\n › Selección")
  end

  it 'retries selection, quantity and percentage after letters', case_id: 'CLI-27' do
    output = run_example('interactive_rebalance', "q\n1\nQ\nñ\n2\nq\n100\n:q\n")
    expect(output).to include('sin repetir', 'Valor actual: 400', 'Cartera equilibrada')
    expect(output.scan('Dato inválido').size).to eq(3)
  end

  it 'recovers from letters in manual numeric fields and row selection', case_id: 'CLI-28' do
    input = "m\nq\n1\nABC\nx\n10\nq\n1\nQ\n3\n80\nq\n1\n100\n:q\n"
    output = run_example('interactive_rebalance', input)
    expect(output.scan('Dato inválido').size).to eq(5)
    expect(output).to include('Valor actual: 30', 'Cartera equilibrada')
  end
end
