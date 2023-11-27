begin
  AUTO_TRACK_INTEGRATION_PARAMS = YAML.load_file('config/auto_track_params.yml')
rescue 
  Rails.logger.info("########## Unable to load auto track config")
  AUTO_TRACK_INTEGRATION_PARAMS = Hash.new { |h, k| h[k] = {} }
end
