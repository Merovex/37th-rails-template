require "ipaddr"
require "resolv"
require "openssl"
require "net/http"

class Webhook::Delivery < ApplicationRecord
  self.table_name = "webhook_deliveries"

  BLOCKED_RANGES = [
    IPAddr.new("10.0.0.0/8"),
    IPAddr.new("172.16.0.0/12"),
    IPAddr.new("192.168.0.0/16"),
    IPAddr.new("127.0.0.0/8"),
    IPAddr.new("169.254.0.0/16"),
    IPAddr.new("::1"),
    IPAddr.new("fc00::/7"),
    IPAddr.new("fe80::/10")
  ].freeze

  belongs_to :webhook

  enum :status, { pending: 0, delivered: 1, failed: 2 }

  def deliver!
    return mark_failed!("Blocked target") unless safe_to_deliver?

    uri = URI.parse(webhook.url)
    Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 5, read_timeout: 10) do |http|
      request = Net::HTTP::Post.new(uri.request_uri, signed_headers.merge("Content-Type" => "application/json"))
      request.body = payload.to_json
      response = http.request(request)
      update!(
        status: (200..299).cover?(response.code.to_i) ? :delivered : :failed,
        response_code: response.code.to_i,
        delivered_at: Time.current
      )
    end
  rescue => error
    mark_failed!(error.message)
  end

  private
    def safe_to_deliver?
      uri = URI.parse(webhook.url)
      return false unless uri.host
      Resolv.getaddresses(uri.host).all? do |address|
        ip = IPAddr.new(address)
        BLOCKED_RANGES.none? { |range| range.include?(ip) }
      end
    rescue IPAddr::InvalidAddressError, Resolv::ResolvError
      false
    end

    def signed_headers
      timestamp = Time.current.to_i
      digest = OpenSSL::HMAC.hexdigest("SHA256", webhook.secret, "#{timestamp}.#{payload.to_json}")
      { "X-Webhook-Signature" => "t=#{timestamp},v1=#{digest}" }
    end

    def mark_failed!(message)
      update!(status: :failed, error_message: message)
    end
end
