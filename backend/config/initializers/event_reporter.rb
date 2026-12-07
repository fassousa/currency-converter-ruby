# frozen_string_literal: true

Rails.application.config.to_prepare do
  Rails.event.subscribers.each do |entry|
    Rails.event.unsubscribe(entry[:subscriber]) if entry[:subscriber].is_a?(StructuredJsonEventSubscriber)
  end

  Rails.event.subscribe(StructuredJsonEventSubscriber.new) do |event|
    # Lograge formats HTTP request lifecycle logs; forward domain, cache, and API events here.
    !event[:name].start_with?('action_controller.')
  end
end
