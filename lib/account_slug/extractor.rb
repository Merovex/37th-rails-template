class AccountSlug::Extractor
  def initialize(app)
    @app = app
  end

  def call(env)
    request = ActionDispatch::Request.new(env)
    account = nil

    if (match = request.path_info.match(AccountSlug::PATH_INFO_MATCH)) &&
       (account = Account.find_by(slug: match[2]))
      remainder = request.path_info.sub(match[1], "")
      request.engine_script_name = request.script_name = match[1]
      request.path_info = remainder.empty? ? "/" : remainder
    end

    if account
      Current.with_account(account) { @app.call(env) }
    else
      Current.without_account { @app.call(env) }
    end
  rescue ActiveRecord::NoDatabaseError, ActiveRecord::StatementInvalid
    @app.call(env)
  end
end
