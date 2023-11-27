begin
  SMS_PARAMS = YAML.load_file('config/sms_params.yml')
rescue 
  Rails.logger.info("########## Unable to load sms config")
  SMS_PARAMS = Hash.new { |h, k| h[k] = {} }
end
