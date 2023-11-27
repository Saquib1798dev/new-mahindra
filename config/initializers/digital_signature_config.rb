begin
  DIGITAL_SIGNATURE_PARAMS = YAML.load_file('config/digital_signature.yml')
rescue 
  puts("########## Unable to load digital signature config")
  Rails.logger.info("########## Unable to load digital signature config")
  DIGITAL_SIGNATURE_PARAMS = Hash.new { |h, k| h[k] = {} }
end