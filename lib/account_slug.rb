module AccountSlug
  PATTERN = /[a-z0-9][a-z0-9_-]{1,62}/
  PATH_INFO_MATCH = /\A(\/(#{PATTERN}))/
end
