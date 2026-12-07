# frozen_string_literal: true

require 'rails_helper'

RSpec.describe StructuredJsonEventSubscriber do
  describe 'Rails.event integration' do
    it 'is subscribed to Rails.event and formats events with context and tags as JSON' do
      allow(Rails.logger).to receive(:info)

      Rails.event.set_context(request_id: 'req-123', user_id: 99)
      Rails.event.tagged(:billing) do
        Rails.event.notify('transaction.created', transaction_id: 7, from_currency: 'USD', to_currency: 'BRL')
      end

      expect(Rails.logger).to have_received(:info) do |msg|
        json = JSON.parse(msg)
        expect(json).to include(
          'event' => 'transaction.created',
          'transaction_id' => 7,
          'from_currency' => 'USD',
          'to_currency' => 'BRL',
          'context' => { 'request_id' => 'req-123', 'user_id' => 99 },
          'tags' => ['billing'],
        )
      end
    ensure
      Rails.event.clear_context
    end

    it 'filters out action_controller lifecycle events handled by Lograge' do
      registration = Rails.event.subscribers.find do |entry|
        entry[:subscriber].is_a?(described_class)
      end

      expect(registration).not_to be_nil
      expect(registration[:filter].call(name: 'action_controller.request_completed')).to be(false)
      expect(registration[:filter].call(name: 'transaction.created')).to be(true)
    end
  end

  describe 'Transactions::Create structured events' do
    it 'emits transaction.created via Rails.event when a conversion succeeds' do
      user = create(:user)
      provider = instance_double(ExchangeRateProvider)
      allow(provider).to receive(:fetch_rate).with(from: 'USD', to: 'BRL').and_return(BigDecimal('5.0'))

      captured_events = []
      capture_subscriber = Class.new do
        define_method(:initialize) { |sink| @sink = sink }
        define_method(:emit) { |event| @sink << event }
      end.new(captured_events)

      Rails.event.subscribe(capture_subscriber)
      transaction = Transactions::Create.new(user: user, exchange_rate_provider: provider)
                                        .call(from_currency: 'usd', to_currency: 'brl', from_value: '10.00')

      created_event = captured_events.find { |event| event[:name] == 'transaction.created' }
      expect(created_event).not_to be_nil
      expect(created_event[:payload]).to include(
        transaction_id: transaction.id,
        user_id: user.id,
        from_currency: 'USD',
        to_currency: 'BRL',
      )
    ensure
      Rails.event.unsubscribe(capture_subscriber) if capture_subscriber
    end
  end
end
