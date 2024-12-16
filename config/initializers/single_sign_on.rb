begin
  SSO_INTEGRATION_PARAMS = YAML.load_file('config/sso_params.yml')
rescue 
  Rails.logger.info("########## Unable to load sso config")
  SSO_INTEGRATION_PARAMS = Hash.new { |h, k| h[k] = {} }
end