class Current < ActiveSupport::CurrentAttributes
  attribute :session, :account, :user
  attribute :user_agent, :ip_address, :request_id

  def identity
    session&.identity
  end

  def authenticated?
    session.present?
  end

  def with_account(value, &)
    with(account: value, &)
  end

  def without_account(&)
    with(account: nil, &)
  end
end
