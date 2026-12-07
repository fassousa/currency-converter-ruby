# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WarmExchangeRatesJob do
  include ActiveJob::TestHelper

  let(:provider) { instance_double(ExchangeRateProvider) }
  let(:currencies) { %w[BRL USD EUR] }

  before do
    allow(ExchangeRateProvider).to receive(:new).and_return(provider)
  end

  it 'warms exchange rates in Rails.cache for every supported pair' do
    allow(provider).to receive(:fetch_rates).with(from: 'BRL', to_currencies: %w[USD EUR])
                                            .and_return({ 'USD' => BigDecimal('0.2'), 'EUR' => BigDecimal('0.18') })
    allow(provider).to receive(:fetch_rates).with(from: 'USD', to_currencies: %w[BRL EUR])
                                            .and_return({ 'BRL' => BigDecimal('5.0'), 'EUR' => BigDecimal('0.9') })
    allow(provider).to receive(:fetch_rates).with(from: 'EUR', to_currencies: %w[BRL USD])
                                            .and_return({ 'BRL' => BigDecimal('5.5'), 'USD' => BigDecimal('1.1') })

    perform_enqueued_jobs { described_class.perform_later(currencies) }

    today = Date.current.strftime('%Y-%m-%d')
    expect(Rails.cache.read("exchange_rate:BRL:USD:#{today}")).to eq('0.2')
    expect(Rails.cache.read("exchange_rate:USD:BRL:#{today}")).to eq('5.0')
    expect(Rails.cache.read("exchange_rate:EUR:USD:#{today}")).to eq('1.1')
  end

  it 'resumes from the persisted continuation cursor after an interruption' do
    fail_once = true

    allow(provider).to receive(:fetch_rates).with(from: 'BRL', to_currencies: %w[USD EUR])
                                            .and_return({ 'USD' => BigDecimal('0.2'), 'EUR' => BigDecimal('0.18') })
    allow(provider).to receive(:fetch_rates).with(from: 'USD', to_currencies: %w[BRL EUR]) do
      if fail_once
        fail_once = false
        raise ExchangeRateUnavailableError, 'transient failure'
      end

      { 'BRL' => BigDecimal('5.0'), 'EUR' => BigDecimal('0.9') }
    end
    allow(provider).to receive(:fetch_rates).with(from: 'EUR', to_currencies: %w[BRL USD])
                                            .and_return({ 'BRL' => BigDecimal('5.5'), 'USD' => BigDecimal('1.1') })

    perform_enqueued_jobs do
      described_class.perform_later(currencies)
    end

    # BRL was already completed before USD failed, so it should only be fetched once
    expect(provider).to have_received(:fetch_rates).with(from: 'BRL', to_currencies: %w[USD EUR]).once
    expect(provider).to have_received(:fetch_rates).with(from: 'USD', to_currencies: %w[BRL EUR]).twice
    expect(provider).to have_received(:fetch_rates).with(from: 'EUR', to_currencies: %w[BRL USD]).once

    today = Date.current.strftime('%Y-%m-%d')
    expect(Rails.cache.read("exchange_rate:USD:BRL:#{today}")).to eq('5.0')
    expect(Rails.cache.read("exchange_rate:EUR:USD:#{today}")).to eq('1.1')
  end
end
