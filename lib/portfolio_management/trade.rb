# frozen_string_literal: true

module PortfolioManagement
  Trade = Data.define(:symbol, :side, :quantity, :amount)
end
