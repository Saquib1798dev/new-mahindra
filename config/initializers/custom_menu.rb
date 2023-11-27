begin
  CUSTOM_MENU = YAML.load_file('config/custom_menu.yaml')
rescue 
  Rails.logger.info("########## Unable to load custom menu config")
  CUSTOM_MENU = Hash.new { |h, k| h[k] = {} }
end

