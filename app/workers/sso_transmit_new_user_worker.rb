class SSOTransmitNewUserWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user
    sso = SSOIntegration::UserApi.new(user, AppRequestConcern.user_access_token)
    sso.transmit_new_user
  end
end