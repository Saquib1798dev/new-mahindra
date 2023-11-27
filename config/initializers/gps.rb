begin
  GPS_INTEGRATION_PARAMS = YAML.load_file('config/gps_params.yml')
rescue 
  Rails.logger.info("########## Unable to load gps config")
  GPS_INTEGRATION_PARAMS = Hash.new { |h, k| h[k] = {} }
end
begin
  PTL_GPS_INTEGRATION_PARAMS = YAML.load_file('config/ptl_gps_params.yml')
rescue
  Rails.logger.info("########## Unable to load ptl gps config")
  PTL_GPS_INTEGRATION_PARAMS = Hash.new { |h, k| h[k] = {} }
end

