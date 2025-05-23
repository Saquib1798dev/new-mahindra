class ScheduledPulse < ActiveRecord::Base 
  validates_presence_of :pulse_config_id, :name

  belongs_to :pulse_config

  serialize :recepients, Array
  serialize :saved_criteria_json, Hash
  serialize :additional_recepients, Array
  serialize :customer_recepients, Array

  has_many :events, as: :eventable, dependent: :destroy

  before_validation :modify_additional_recepients

  VIEW_TYPE_QUESTION = 'question'
  URL_TYPE_DOWNLOAD  = 'download'
  URL_TYPE_VIEW      = 'view'

  def generate_url(url_type=URL_TYPE_DOWNLOAD)
    get_company_analytics_config
    locked_parameters = pulse_config.locked_parameters.split(",").map(&:strip)
    mb_params = locked_parameters.map{|p| [p,  value_for(p)] }.to_h

    api_key = @company_analytics_config.api_key || Rails.application.config.metabase_api_key || nil

    payload = {
      :resource => { VIEW_TYPE_QUESTION => pulse_config.metabase_id},
      :params => mb_params,
      :exp => Time.now.to_i + 1800
    }

    token = JWT.encode payload, api_key
    base_url = @company_analytics_config.analytics_base_url || Rails.application.config.default_metabase_base_url || nil
    criterias = saved_criteria_json.map{|k,v| "#{k.gsub(/\s/, '_').downcase}=#{CGI.escape(v)}" }.join("&")

    _url = "#{base_url.to_s}/embed/#{VIEW_TYPE_QUESTION}/#{token}#{ '.csv' if url_type == URL_TYPE_DOWNLOAD}#{'?' if criterias.present? }#{criterias.presence}"
    Rails.logger.info("URL: #{_url}")
    _url
  end

  def all_recepients
    (User.where(id: [self.recepients + self.customer_recepients].flatten.uniq).pluck(:email).to_a + [self.additional_recepients]).flatten
  end

  def send_email_to_users_offline
    if SidekiqWorker.is_worker_active?(SendEmailToUsersWorker)
      Rails.logger.info("▶ Sidekiq active - queuing SendEmailToUsersWorker for #{self.class}(#{self.id})")
      SendEmailToUsersWorker.perform_async(self.class.name, self.id)
    else
      Rails.logger.info("🔁 Sidekiq inactive - falling back to Delayed Job for send_email_to_users on #{self.class}(#{self.id})")
      self.send_later(:send_email_to_users)
    end    
  end

  def send_email_to_users
    if SidekiqWorker.is_worker_active?(NotificationMailerSendAdvancedReportWorker)
      Rails.logger.info("ScheduledPulse---send_email_to_users---NotificationMailerSendAdvancedReportWorker---")
      NotificationMailerSendAdvancedReportWorker.set(queue: 'reports').perform_async(self.id)
    else
      Rails.logger.info("ScheduledPulse---send_email_to_users---DelayedJob---")
      NotificationMailer.send_later_with_options({queue: 'reports'}, :send_advanced_report, self)
    end
  end

  def create_general_event(attrs, event_type=Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :description => attrs[:description].presence || 'General Event')
  end

  def get_executable_data
    _url      = self.generate_url
    _response = get_actual_response(_url)
    [_url, _response]
  end

  def get_actual_response(requested_url, limit=3)
    raise Exception.new("HTTP redirect stack too deep") if limit == 0

    url  = URI.parse(requested_url)
    req  = Net::HTTP::Get.new(url.path)
    http = Net::HTTP.start(url.host, url.port, use_ssl: true)
    response =  http.request(req)
    case response.code.to_i
    when 302 then get_actual_response(response['location'], limit-1)
    else response
    end
  end

  private

  def value_for(parameter)
    return "" unless creator.present?
    value = creator.send(parameter.to_s.to_sym)
    value.is_a?(Array) ? value : value.to_s
  end

  def modify_additional_recepients
    self.additional_recepients = additional_recepients.split(',').collect(&:strip) if additional_recepients_changed? && additional_recepients.is_a?(String)
  end

  def get_company_analytics_config
    @company_analytics_config ||= CompanyAnalyticsConfig.find_by_company_id(pulse_config.company_id)
  end
end

# == Schema Information
#
# Table name: scheduled_pulses
#
#  id                    :integer          not null, primary key
#  name                  :string(255)
#  pulse_config_id       :integer
#  periodicity           :string(255)
#  recepients            :string(255)
#  saved_criteria_json   :text
#  is_active             :boolean
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  additional_recepients :string(255)
#  customer_recepients   :string(255)
#  customer_id           :integer
#
