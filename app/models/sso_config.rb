class SsoConfig < ActiveRecord::Base
  has_many  :company

  # Use this method to add new configuration
  def self.add_sso_config_from_url(name, url, entity_id = nil, custom_logout_url=nil)
    sso_config = SsoConfig.new(name: name, idp_metadata_url: url, custom_logout_url: custom_logout_url)
    sso_config.uid=([*('a'..'z')]*5).shuffle[0,16].join
    sso_config.generate_config_from_idp_metadata_url(url, entity_id)
  end

  def self.add_sso_config_from_xml(name, file_path, entity_id=nil, custom_logout_url=nil)
    sso_config = SsoConfig.new(name: name, custom_logout_url: custom_logout_url)
    sso_config.uid=([*('a'..'z')]*5).shuffle[0,16].join
    sso_config.generate_config_from_file(file_path, entity_id)
  end

  def settings(root_url)
    settings = idp_settings
    return unless settings.present?
    settings.assertion_consumer_service_url = assertion_consumer_service_url(root_url)
    settings.sp_entity_id = sp_entity_id(root_url)
    settings.single_logout_service_url=slo_logout_url(root_url)
    settings.security["authn_requests_signed"]   = true     # Enable or not signature on AuthNRequest
    settings.security["logout_requests_signed"]  = true     # Enable or not signature on Logout Request
    settings.security["want_assertions_signed"]  = true     # Enable or not the requirement of signed assertion
    settings.security["metadata_signed"]         = true     # Enable or not signature on Metadata
    settings
  end

  def assertion_consumer_service_url(root_url)
    URI.join(root_url, "sso/#{uid}/login").to_s
  end

  def sp_entity_id(root_url)
    URI.join(root_url, "sso/#{uid}").to_s
  end

  def desktop_login_url(root_url)
    URI.join(root_url, "sso/#{uid}/init").to_s
  end

  def mobile2_login_url(root_url)
    URI.join(root_url, "sso/#{uid}/mobile2").to_s
  end

  def sp_metadata_url(root_url)
    URI.join(root_url, "sso/#{uid}/metadata").to_s
  end

  def slo_logout_url(root_url)
    URI.join(root_url, "sso/#{uid}/logout").to_s
  end

  def idp_settings
    return nil unless config_json.present?
    settings = OneLogin::RubySaml::Settings.new(JSON.parse(config_json))
  end

  # Use this method in case there is need to regenrate the settings
  # for exising configuration from url. For example certs changed on idp side.
  # If entity id is not passed, it uses one already available in configuration.
  # Or it uses first entity_id available in metadata.
  def generate_config_from_idp_metadata_url(url = nil, entity_id = nil)
    self.idp_metadata_url = url if url.present?
    entity_id = case 
                when entity_id.present?
                  entity_id
                when config_json.present?
                  idp_settings.idp_entity_id
                else
                  nil
                end
    idp_metadata_parser = OneLogin::RubySaml::IdpMetadataParser.new

    settings_hash = idp_metadata_parser.parse_remote_to_hash(self.idp_metadata_url, true, entity_id: entity_id)
    #TODO: Need to add more settings
    self.config_json = settings_hash.to_json
    self.save!
  end

  # Use this method in case there is need to regenrate the settings
  # for exising configuration from metadata xml file.
  # If entity id is not passed, it uses one already available in configuration.
  # Or it uses first entity_id available in metadata.
  def generate_config_from_file(file_path, entity_id = nil)
    entity_id = case
                when entity_id.present?
                  entity_id
                when config_json.present?
                  idp_settings.idp_entity_id
                else
                  nil
                end
    idp_metadata_parser = OneLogin::RubySaml::IdpMetadataParser.new
    metadata = File.read(file_path)
    settings_hash = idp_metadata_parser.parse(metadata, entity_id: entity_id)
    self.config_json = settings_hash.to_json
    self.save!
  end

  def metadata(root_url)
    metadata = OneLogin::RubySaml::Metadata.new
    raise "Settings not avaiable" unless config_json.present?
    metadata.generate(settings(root_url))
  end

end

# == Schema Information
#
# Table name: sso_configs
#
#  id                :integer          not null, primary key
#  name              :string(50)
#  uid               :string(20)
#  idp_metadata_url  :string(100)
#  config_json       :text
#  custom_logout_url :string(100)
#  creator_id        :integer
#  updater_id        :integer
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_sso_configs_on_uid  (uid)
#
