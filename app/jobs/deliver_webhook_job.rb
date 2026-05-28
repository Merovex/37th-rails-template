class DeliverWebhookJob < ApplicationJob
  queue_as :default
  retry_on Timeout::Error, Net::OpenTimeout, Net::ReadTimeout,
    wait: :polynomially_longer, attempts: 5

  def perform(delivery)
    delivery.deliver!
  end
end
