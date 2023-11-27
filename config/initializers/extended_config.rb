module ShipxExtendedConfig
  class << self
    def default_settings(yml_file_name)
      ### Let booting fail if expected default file is missing.
      file = "#{Rails.application.paths["config"].first}/#{yml_file_name}" 
      YAML.load_file(file).presence || {}
    end

    def environment_specific_settings(yml_file_name)
      file = "#{Rails.application.paths["config"].first}/extended/#{Rails.env}/#{yml_file_name}"
      if File.exists?(file)
        env_settings = YAML.load_file(file).presence || {}
        puts("########## Overrode #{yml_file_name} with #{Rails.env} specific file") if Rails.env.production?
      end
      env_settings.presence || {}
    end
  end

  extended_properties_config =  YAML.load_file("config/extended_properties.yml").presence || {}
  extended_properties_config.each do |properties_namespace, properties_file_name|
    settings = default_settings(properties_file_name).merge(environment_specific_settings(properties_file_name))
    properties_set = ActiveSupport::OrderedOptions.new
    settings.each { |key, value| properties_set.define_singleton_method(key.to_sym) {value} }
    Rails.application.config.tap { |config| config.define_singleton_method(properties_namespace.to_sym) {properties_set} }
  end

end
