class ApiMetadata < ActiveRecord::Base
    def self.api_tracking_mode_is_basic?
      Rails.application.config.api_tracking_mode == "basic"
    end

    def self.api_tracking_mode_is_full?
      Rails.application.config.api_tracking_mode == "full"
    end

    def self.api_tracking_mode_is_none?
      Rails.application.config.api_tracking_mode == "none"
    end

end

# == Schema Information
#
# Table name: api_metadata
#
#  id                 :integer          not null, primary key
#  user_id            :integer
#  guid               :string(255)
#  shipx_customer_id  :integer
#  request_tag        :string(255)
#  user_agent         :string(255)
#  login_type         :string(255)
#  api_input          :text
#  response_http_code :integer
#  api_error_code     :string(255)
#  api_error_message  :string(255)
#  client_ip          :string(255)
#  created_at         :datetime
#  updated_at         :datetime
#  creator_id         :integer
#  updater_id         :integer
#  controller         :string(100)
#  action             :string(50)
#  format             :string(100)
#  uri                :string(4000)
#  ref1               :string(4000)
#  ref2               :string(4000)
#  ref3               :string(4000)
#
