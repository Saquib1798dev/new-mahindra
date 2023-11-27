begin
  ROUTE_PLANNING_INTEGRATION_PARAMS = YAML.load_file('config/route_planning_params.yml')
rescue 
  Rails.logger.info("########## Unable to load Route Planning config")
  ROUTE_PLANNING_INTEGRATION_PARAMS = Hash.new { |h, k| h[k] = {} }
end