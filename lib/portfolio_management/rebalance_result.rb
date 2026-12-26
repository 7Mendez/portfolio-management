# frozen_string_literal: true

module PortfolioManagement
  RebalanceResult = Data.define(:trades, :remaining_cash, :warning)
end
