begin
  EWAY_BILL_GSP_INTEGRATION_PARAMS = YAML.load_file('config/eway_bill_gsp.yml')
rescue 
  Rails.logger.info("########## Unable to load eway bill gsp config")
  EWAY_BILL_GSP_INTEGRATION_PARAMS = Hash.new { |h, k| h[k] = {} }
end
