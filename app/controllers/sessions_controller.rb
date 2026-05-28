class SessionsController < ApplicationController
  disallow_account_scope
  require_unauthenticated_access except: :destroy

  rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> { redirect_to new_session_path, alert: "Try again later." }

  def new
  end

  def create
    identity = Identity.find_or_create_by!(email_address: email_address)
    magic_link = identity.send_magic_link
    session[:pending_email_address] = identity.email_address
    serve_development_magic_link(magic_link)
    redirect_to new_session_magic_link_path
  end

  def destroy
    terminate_session
    redirect_to new_session_path, notice: "Signed out."
  end

  private
    def email_address
      params.expect(session: [:email_address]).fetch(:email_address)
    end

    def serve_development_magic_link(magic_link)
      flash[:magic_link_code] = magic_link.code if Rails.env.development?
    end
end
