# frozen_string_literal: true

# Resumable job that warms the 24h exchange-rate cache across supported currency pairs.
# Uses ActiveJob::Continuable so interruptions during deploys resume from the last processed currency.
class WarmExchangeRatesJob < ApplicationJob
  include ActiveJob::Continuable

  queue_as :default

  def perform(currencies = Transaction::SUPPORTED_CURRENCIES)
    step(:warm_rates, start: 0) do |step|
      currencies[step.cursor..].each do |base_currency|
        warm_currency_pair_group(base_currency, currencies)
        step.advance!
      end
    end
  end

  private

  def warm_currency_pair_group(base_currency, currencies)
    targets = currencies.reject { |currency| currency == base_currency }
    return if targets.empty?

    rates = provider.fetch_rates(from: base_currency, to_currencies: targets)
    cache_date = Date.current.strftime('%Y-%m-%d')

    rates.each do |target, rate|
      next unless rate

      Rails.cache.write(
        "exchange_rate:#{base_currency}:#{target}:#{cache_date}",
        rate.to_s,
        expires_in: ExchangeRateProvider::CACHE_EXPIRATION,
      )
    end
  end

  def provider
    @provider ||= ExchangeRateProvider.new
  end
end
