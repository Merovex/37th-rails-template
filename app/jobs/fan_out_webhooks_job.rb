class FanOutWebhooksJob < ApplicationJob
  queue_as :default

  def perform(event_type, payload)
    Current.account.webhooks.active.subscribed_to(event_type).find_each do |webhook|
      delivery = webhook.deliveries.create!(event_type: event_type, payload: payload)
      DeliverWebhookJob.perform_later(delivery)
    end
  end
end
