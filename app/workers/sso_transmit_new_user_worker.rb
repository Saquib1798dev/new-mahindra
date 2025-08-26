require 'json'
require 'net/http'
require 'uri'
class SSOTransmitNewUserWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(user_id, token)
    user = User.find_by(id: user_id)
    return unless user
    sso = SSOIntegration::UserApi.new(user, token)
    sso.transmit_new_user
  end
end