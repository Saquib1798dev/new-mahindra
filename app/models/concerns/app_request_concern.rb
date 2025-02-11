module AppRequestConcern
  def self.env_url_keyword
    Thread.current[:env_url_keyword]
  end

  def self.env_url_keyword=(value)
    Thread.current[:env_url_keyword] = value
  end

  def self.user_access_token
    Thread.current[:access_token]
  end

  def self.user_access_token=(value)
    Thread.current[:access_token] = value
  end
end