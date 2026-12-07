# frozen_string_literal: true

# Subscribes to Rails 8.1 Structured Event Reporting (Rails.event) and
# emits single-line JSON entries through Rails.logger.
class StructuredJsonEventSubscriber
  DEBUG_EVENTS = %w[cache_hit cache_miss].freeze

  def emit(event)
    payload = event[:payload] || {}
    level = log_level_for(event[:name], payload)

    entry = payload.merge(
      event: event[:name],
      timestamp: Time.current.iso8601,
    )
    entry[:context] = event[:context] if event[:context].present?
    entry[:tags] = event[:tags].keys if event[:tags].present?

    Rails.logger.public_send(level, entry.to_json)
  end

  private

  def log_level_for(name, payload)
    return :debug if DEBUG_EVENTS.include?(name)
    return :error if payload[:success] == false
    return :warn if payload[:slow_request]

    :info
  end
end
