# app/workers/sso_transmit_new_user_worker.rb
require 'json'
require 'net/http'
require 'uri'

class SSOTransmitNewUserWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(user_id, token)
    #env_key = (ENV['SSO_ENV_KEY'].presence || Rails.env).to_s
    #AppRequestConcern.singleton_class.send(:define_method, :env_url_keyword) { env_key }

    #cfg = (defined?(SSO_INTEGRATION_PARAMS) && SSO_INTEGRATION_PARAMS[env_key]) || {}
    #raise "SSO config missing for #{env_key}" if cfg.blank?
    #%w[login_url create_user_url].each { |k| raise "SSO #{k} missing for #{env_key}" if cfg[k].to_s.strip.empty? }
    #raise "Blank SSO access token" if token.to_s.strip.empty?
    user = User.find(user_id)
    SSOIntegration::UserApi.new(user, token).transmit_new_user
  rescue => e
    Rails.logger.error "SSOTransmitNewUserWorker: user_id=#{user_id} #{e.class}: #{e.message}"
    raise
  end
end
