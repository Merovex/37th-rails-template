class Sessions::MagicLinksController < ApplicationController
  disallow_account_scope
  require_unauthenticated_access

  rate_limit to: 10, within: 15.minutes, only: :create,
    with: -> { redirect_to new_session_magic_link_path, alert: "Wait 15 minutes, then try again." }

  def new
  end

  def create
    if (magic_link = MagicLink.consume(code)) && pending_email_address_matches?(magic_link)
      start_new_session_for magic_link.identity
      redirect_to after_sign_in_url
    else
      redirect_to new_session_magic_link_path, alert: "Invalid or expired code."
    end
  end

  private
    def code
      params.expect(:code)
    end

    def pending_email_address_matches?(magic_link)
      session[:pending_email_address] == magic_link.identity.email_address
    end

    def after_sign_in_url
      account = Current.session.identity.accounts.first
      account ? "/#{account.slug}" : new_account_path
    end
end
