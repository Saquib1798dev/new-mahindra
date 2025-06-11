custom_env_path = Rails.root.join('config', 'custom_env.yml')

if File.exist?(custom_env_path)
  all_config = YAML.load_file(custom_env_path)

  # Load only the current environment's variables
  env_config = all_config[Rails.env] || {}

  env_config.each do |key, value|
    ENV[key] ||= value.to_s  # Set only if not already defined
  end
end
