begin
  E_INVOICE_INTEGRATION_PARAMS = YAML.load_file('config/e_invoice_params.yml')
rescue 
  Rails.logger.info("########## Unable to load e_invoice config")
  E_INVOICE_INTEGRATION_PARAMS = Hash.new { |h, k| h[k] = {} }
end
