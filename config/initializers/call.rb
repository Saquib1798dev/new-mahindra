begin
  CALL_INTEGRATION_PARAMS = YAML.load_file('config/call_params.yml')
rescue 
  Rails.logger.info("########## Unable to load call config")
  CALL_INTEGRATION_PARAMS = Hash.new { |h, k| h[k] = {} }
end
