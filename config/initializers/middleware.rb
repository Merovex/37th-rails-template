require "account_slug"
require "account_slug/extractor"

Rails.application.config.middleware.insert_after Rack::TempfileReaper, AccountSlug::Extractor
