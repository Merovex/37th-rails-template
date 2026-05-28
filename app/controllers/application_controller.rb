class ApplicationController < ActionController::Base
  include Authentication

  allow_browser versions: :modern

  before_action :set_current_request_details

  private
    def set_current_request_details
      Current.request_id = request.request_id
      Current.user_agent = request.user_agent
      Current.ip_address = request.remote_ip
    end
end
