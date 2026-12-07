# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SolidCache::Store do
  it 'stores and retrieves cached exchange rates in the database' do
    store = described_class.new(namespace: 'test_solid_cache')
    expect do
      store.write('exchange_rate:USD:BRL:test', '5.25', expires_in: 24.hours)
    end.to change(SolidCache::Entry, :count).by(1)

    expect(store.read('exchange_rate:USD:BRL:test')).to eq('5.25')
  end
end
