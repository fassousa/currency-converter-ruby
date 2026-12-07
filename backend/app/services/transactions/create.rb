# frozen_string_literal: true

module Transactions
  # Service object for creating currency conversion transactions
  # Handles: rate fetching, conversion calculation, and persistence
  class Create
    def initialize(user:, exchange_rate_provider: nil)
      @user = user
      @exchange_rate_provider = exchange_rate_provider || ExchangeRateProvider.new
    end

    # Create a new transaction with currency conversion
    # @param from_currency [String] Source currency code
    # @param to_currency [String] Target currency code
    # @param from_value [String, Numeric] Amount to convert
    # @return [Transaction] Created transaction
    # @raises [ApplicationError] When validation fails
    # @raises [CurrencyNotSupportedError] When currency is invalid
    # @raises [ExchangeRateUnavailableError] When rate cannot be fetched
    # @raises [ActiveRecord::RecordInvalid] When transaction validation fails
    def call(from_currency:, to_currency:, from_value:)
      from_currency = Transaction.normalize_value_for(:from_currency, from_currency)
      to_currency = Transaction.normalize_value_for(:to_currency, to_currency)

      validate_params!(from_currency, to_currency, from_value)

      rate = fetch_exchange_rate(from_currency, to_currency)
      to_value = calculate_converted_value(from_value, rate)

      build_transaction(
        from_currency: from_currency,
        to_currency: to_currency,
        from_value: from_value,
        to_value: to_value,
        rate: rate,
      ).tap do |transaction|
        transaction.save!
        emit_transaction_created_event(transaction)
      end
    end

    private

    def validate_params!(from_currency, to_currency, from_value)
      errors = []
      errors << 'Source currency is required' if from_currency.blank?
      errors << 'Target currency is required' if to_currency.blank?
      errors << 'Amount must be greater than zero' if from_value.blank? || from_value.to_f <= 0
      errors << 'Source and target currencies must be different' if from_currency == to_currency

      return if errors.empty?

      raise ApplicationError.new(
        errors.join(', '),
        status: :unprocessable_content,
        error_code: 'validation_error',
        details: { errors: errors },
      )
    end

    def fetch_exchange_rate(from_currency, to_currency)
      Rails.event.notify('exchange_rate.fetch_started', from_currency: from_currency, to_currency: to_currency)

      @exchange_rate_provider.fetch_rate(
        from: from_currency,
        to: to_currency,
      ).tap do |rate|
        Rails.event.notify(
          'exchange_rate.fetched',
          from_currency: from_currency,
          to_currency: to_currency,
          rate: rate.to_s,
        )
      end
    end

    def emit_transaction_created_event(transaction)
      Rails.event.notify(
        'transaction.created',
        transaction_id: transaction.id,
        user_id: @user.id,
        from_currency: transaction.from_currency,
        to_currency: transaction.to_currency,
        from_value: transaction.from_value.to_s,
        to_value: transaction.to_value.to_s,
        rate: transaction.rate.to_s,
      )
    end

    def calculate_converted_value(from_value, rate)
      # Convert to BigDecimal and calculate, rounding to 4 decimal places
      (BigDecimal(from_value.to_s) * rate).round(4)
    end

    def build_transaction(from_currency:, to_currency:, from_value:, to_value:, rate:)
      @user.transactions.build(
        from_currency: from_currency,
        to_currency: to_currency,
        from_value: BigDecimal(from_value.to_s),
        to_value: to_value,
        rate: rate,
        timestamp: Time.current.utc,
      )
    end
  end
end
