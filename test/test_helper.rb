ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)
    fixtures :all
  end
end

class ActionDispatch::IntegrationTest
  setup do
    Current.account = accounts(:acme)
  end

  def sign_in_as(identity)
    session = identity.sessions.create!
    Current.session = session
    cookies[:session_token] = Rails.application.message_verifier(Rails.application.secret_key_base).generate(session.signed_id)
  end
end
