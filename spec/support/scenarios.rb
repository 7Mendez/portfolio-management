# frozen_string_literal: true

# Independent acceptance fixtures. Expected movements use signed quantities and unsigned amounts.
module Scenarios
  SYMBOLS = %w[META AAPL MSFT TSLA NVDA AMZN].freeze
  A = [600, 200].freeze
  B = [500, 200, 400].freeze
  D = [600, 300, 100].freeze
  CASES = {
    1 => [A, [5, 35], [30, 70], [], 0],
    2 => [A, [10, 20], [30, 70], [[0, -5, 3000], [1, 15, 3000]], 0],
    3 => [A, [5, 35], [60, 40], [[0, 5, 3000], [1, -15, 3000]], 0],
    4 => [B, [10, 25], [40, 40, 20], [[0, -2, 1000], [1, -5, 1000], [2, 5, 2000]], 0],
    5 => [B, [8, 20, 5], [50, 50], [[0, 2, 1000], [1, 5, 1000], [2, -5, 2000]], 0],
    6 => [[500, 200, 400, 100, 200, 100], [8, 10, 5, 20], [40, 30, nil, nil, 20, 10],
          [[1, 5, 1000], [2, -5, 2000], [3, -20, 2000], [4, 10, 2000], [5, 10, 1000]], 0],
    7 => [B, [8, 30], [40, 40, 20], [[1, -10, 2000], [2, 5, 2000]], 0],
    8 => [A, [10, 20], [0, 100], [[0, -10, 6000], [1, 30, 6000]], 0],
    9 => [A, [], [50, 50], [], 0],
    10 => [D, [nil, nil, 100], [50, 50], [[2, -100, 10_000], [0, 8, 4800], [1, 16, 4800]], 400],
    11 => [D, [nil, nil, 100], [50, 50], [[2, -100, 10_000], [0, '8.33', 4998], [1, 16, 4800]], 202],
    12 => [A, [5, 35], [30, 70], [], 0],
    13 => [[100, 100], [1], [50, 50], [], 0, :insufficient_capital],
    14 => [[100, 100], [1], [0, 100], [[0, -1, 100], [1, 1, 100]], 0],
    15 => [[100, 50], [1], [50, 50], [], 0, :no_improvement],
    16 => [A, [5, 35], [30, 70], [[0, -2, 2000], [1, 7, 1400]], 600],
    17 => [A, [5, 35], [30, 70], [], 0],
    18 => [[100, 40], [1], [60, 40], [], 0, :no_improvement],
    19 => [[100, 60], [1], [40, 60], [[0, -1, 100], [1, 1, 60]], 40],
    20 => [[100, 100], [1], [10, 90], [[0, -1, 100], [1, 1, 100]], 0],
    21 => [[100, 80, 80], [1], [0, 50, 50], [[0, -1, 100], [1, 1, 80]], 20],
    22 => [[100, 40, 60], [1], [40, 45, 15], [[0, -1, 100], [1, 1, 40], [2, 1, 60]], 0],
    23 => [[100, 160], [1], [30, 70], [[0, -1, 100], [1, '0.5', 80]], 20],
    24 => [[100, 40, 40], [1], [30, 35, 35], [[0, -1, 100], [1, 1, 40]], 60]
  }.freeze

  STEPS = { 11 => { 0 => '0.01' }, 23 => { 1 => '0.5' } }.freeze

  def rows(number)
    prices, units, weights = CASES.fetch(number)
    names = [10, 11].include?(number) ? %w[META AAPL CASHCO] : SYMBOLS
    prices.each_index.map { |i| [names[i], prices[i], units[i], weights[i], STEPS.dig(number, i) || 1] }
  end

  def expected(number)
    moves, cash, warning = CASES.fetch(number).drop(3)
    names = rows(number).map(&:first)
    trades = moves.map { |i, q, a| [names[i], decimal(q).positive? ? :buy : :sell, decimal(q).abs, a] }
    [trades.sort, cash, warning]
  end

  def scenario(number)
    build(rows(number))
  end
end
