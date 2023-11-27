class GpsDevice < ActiveRecord::Base
  belongs_to :service_provider
  validates_presence_of     :identifier, :service_provider_id
  validates_uniqueness_of   :identifier, scope: [:service_provider_id], allow_blank: true, message: '^GPS Device Id must be unique'
  before_validation         :sanitize_phone_number, :only => [:create,:update]
  def service_provider_name
    service_provider.try(:name)
  end

  def service_provider_code
    service_provider.try(:code)
  end

  def display_name
    "#{identifier} : #{service_provider_code.presence || service_provider_name}"
  end

  def gps_impl_klass
    @gps_impl_klass ||= service_provider.try(:gps_integration_impl)
  end

  def auto_track_impl_klass
    @auto_track_impl_klass ||= service_provider.try(:tracking_integration_impl)
  end

  def auto_tracking_required?
    auto_track_impl_klass.present?
  end

  def can_track_manually?
    auto_track_impl_klass.present? && auto_track_impl_klass.respond_to?(:can_track_manually?) && auto_track_impl_klass.can_track_manually?
  end

  def auto_track_manually(manifest)
    impl = auto_track_impl_klass
    impl.new(self.service_provider).get_update(manifest) if impl.present?
  end

  def consent_implemented?
    sim_based? && gps_impl_klass.present? && gps_impl_klass.respond_to?(:consent_implemented?) && gps_impl_klass.consent_implemented?
  end

  def reached_destination_implemented?
    gps_impl_klass.present? && gps_impl_klass.respond_to?(:reached_destination_implemented?) && gps_impl_klass.reached_destination_implemented?
  end

  def update_implemented?
    gps_impl_klass.present? && gps_impl_klass.respond_to?(:update_implemented?) && gps_impl_klass.update_implemented?
  end

  def skip_dispatch_update?
    gps_impl_klass.blank? || (gps_impl_klass.respond_to?(:skip_dispatch_update?) && gps_impl_klass.skip_dispatch_update?)
  end

  def skip_delivery_update?
    gps_impl_klass.blank? || (gps_impl_klass.respond_to?(:skip_delivery_update?) && gps_impl_klass.skip_delivery_update?)
  end

  def send_dispatch_event(challan)
    return if gps_impl_klass.blank? || skip_dispatch_update?
    gps_impl_klass.new(service_provider).send_dispatch_event(challan)
  end

  def send_delivery_event(challan)
    return if gps_impl_klass.blank? || skip_delivery_update?
    gps_impl_klass.new(service_provider).send_delivery_event(challan)
  end

  def send_gps_reached_destination_event(challan)
    return unless gps_impl_klass.present? 
    gps_impl_klass.new(service_provider).send_gps_reached_destination_event(challan)
  end

  def send_consent_request(challan)
    return unless consent_implemented?
    gps_impl_klass.new(service_provider).send_consent_request(challan)
  end

  def send_update_request(challan)
    return unless update_implemented?
    gps_impl_klass.new(service_provider).send_update_request(challan)
  end

  def transport_order_ids
    TransportOrderExtension.where(gps_device_id: id).select(:transport_order_id).map(&:transport_order_id)
  end
  
  def challans
    Challan.where(id: transport_order_ids)
  end

  def active_challans
    challans.where(state: [TransportOrder::DISPATCHED, TransportOrder::CREATED])
  end

  def sanitize_phone_number
    self.phone_number = TranstechHelper.normalize_phone(self.phone_number, false)
  end
end

# == Schema Information
#
# Table name: gps_devices
#
#  id                  :integer          not null, primary key
#  service_provider_id :integer
#  identifier          :string(256)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#  phone_number        :string(20)
#  data_provider       :string(64)
#  reference_number    :string(255)
#  sim_based           :boolean          default(FALSE)
#
