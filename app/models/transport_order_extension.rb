class TransportOrderExtension < ActiveRecord::Base
  belongs_to :transport_order
  belongs_to :gps_device
  belongs_to :appointment_slot
  belongs_to :pickup_service_lane,:class_name => 'Lane'
  belongs_to :delivery_service_lane,:class_name => 'Lane'

  after_save :recompute_charges, if: Proc.new { |x| x.is_market_vehicle_previously_changed? && !x.created_at_previously_changed? && x.updated_at_previously_changed? }
  after_update :generate_mobile_number_update_event, if: Proc.new {|t| t.driver_mobile_number_previously_changed?}
  after_save :trigger_ptl_tracking, if: Proc.new {|t| t.driver_mobile_number_previously_changed?}

  validate   :validate_delivery_references, if: Proc.new {|t| (t.changed & ["delivery_ref1_type", "delivery_ref2_type", "delivery_ref1", "delivery_ref2"]).present?}
  validate   :check_for_valid_gst_number, if: Proc.new { |t| t.changed.include?('gst_number') }
  validate   :phone_number_format, if: Proc.new {|t| t.driver_mobile_number.present? && t.driver_mobile_number_changed?}
  validate   :validate_risk_at

  before_update :trigger_analytics_job_for_analytics_invoice_detail
  after_update  :trigger_consent_request, if: :gps_device_id_previously_changed?
  after_update  :call_extension_after_update
  after_update  :compute_and_set_etas, if: :appointment_slot_date_previously_changed? || :appointment_slot_id_previously_changed?
  attr_accessor :ph_country_code

  def recompute_charges
  	return nil if transport_order.try(:attached_vehicle_order).present?
  	is_market_vehicle ? transport_order.try(:compute_rate_and_save) : transport_order.try(:delete_and_recompute_charges)
  end

  def appointment_slot_with_date
  	return nil if appointment_slot_id.blank?
  	"#{TranstechHelper.notify_date_without_time(appointment_slot_date)} #{appointment_slot.try(:name).try(:titleize)}"
  end

  def phone_number_format
    if driver_mobile_number.present? && driver_mobile_number_changed?
      prefix = '+' if ph_country_code.blank?
      errors.add(:base, "Driver Mobile Number should be valid") unless TranstechHelper.valid_for_country?([prefix, driver_mobile_number].join, ph_country_code)
    end
  end

  def generate_mobile_number_update_event
    [transport_order, transport_order.challan.is_a?(Lr) ? transport_order.challan : nil].compact.each do |tr|
      tr.create_general_event({description: "Tracking Mobile Number changed from #{driver_mobile_number_was.presence || '-'} to #{driver_mobile_number.presence || '-'}", creator_id: updater_id})
    end
  end

  def validate_delivery_references
    return unless transport_order.respond_to?(:is_reference_type1_valid?) && transport_order.respond_to?(:is_reference_type2_valid?)
    errors.add(:base, "^Invalid Reference Type 1") if delivery_ref1_type.present? &&  !transport_order.is_reference_type1_valid?(delivery_ref1_type)
    errors.add(:base, "^Invalid Reference Type 2") if delivery_ref2_type.present? && !transport_order.is_reference_type2_valid?(delivery_ref2_type)
    errors.add(:base, "^Reference should have valid reference type") if (delivery_ref1.present? && delivery_ref1_type.blank?) || (delivery_ref2.present? && delivery_ref2_type.blank?)
    errors.add(:base, "^Reference cannot be empty for selected reference type") if (delivery_ref1.blank? && delivery_ref1_type.present?) || (delivery_ref1.blank? && delivery_ref1_type.present?)
  end

  def check_for_valid_gst_number
    if self.gst_number.present?
     errors.add(:base, "Invalid GST number")  unless TranstechHelper.valid_gst_number?(self.gst_number)
    end
  end

  def validate_risk_at
    return unless risk_at.present?
    errors.add(:base, "Invalid Risk") unless [Lr::SHIPPER_RISK,Lr::CARRIER_RISK].include?(self.risk_at)
  end

  def trigger_analytics_job_for_analytics_invoice_detail
    transport_order.try(:trigger_analytics_job_for_analytics_invoice_detail, force=true) if compute_charges_changed?
  end

  def trigger_consent_request
    transport_order.try(:trigger_consent_request) if transport_order.respond_to?(:trigger_consent_request)
  end

  def call_extension_after_update
    return if transport_order.blank?
    ExtensionManager.call_extension(:transport_order_extension_after_update, transport_order.participants, transport_order_extension: self)
  end

  def trigger_ptl_tracking
    return unless transport_order.respond_to?(:can_track_ptl_lr?) && transport_order.can_track_ptl_lr?(true)
    transport_order.trigger_ptl_tracking
  end

  def compute_and_set_etas
    return unless transport_order.respond_to?(:compute_and_set_etas, :include_private)
    TransportOrder.transaction do
      transport_order.send(:compute_and_set_etas)
      transport_order.save!
    end
  end

  def ptl_tracking_impl_klass(_challan)
    _challan.try(:ptl_tracking_impl_klass)
  end

  def send_ptl_consent_request(_challan)
    return unless _challan.present? && ptl_tracking_impl_klass(_challan).present?
    ptl_tracking_impl_klass(_challan).new(_challan.service_provider).send_ptl_consent_request(_challan)
  end

  def send_ptl_start_request(_challan)
    return unless _challan.present? && ptl_tracking_impl_klass(_challan).present?
    ptl_tracking_impl_klass(_challan).new(_challan.service_provider).send_ptl_start_request(_challan)
  end

  def send_ptl_stop_request(_challan)
    return unless _challan.present? && ptl_tracking_impl_klass(_challan).present?
    ptl_tracking_impl_klass(_challan).new(_challan.service_provider).send_ptl_stop_request(_challan)
  end

  def send_ptl_dispatch_request(_challan)
    return unless _challan.present? && ptl_tracking_impl_klass(_challan).present?
    ptl_tracking_impl_klass(_challan).new(_challan.service_provider).send_ptl_dispatch_request(_challan)
  end

  def send_ptl_delivery_request(_challan)
    return unless _challan.present? && ptl_tracking_impl_klass(_challan).present?
    ptl_tracking_impl_klass(_challan).new(_challan.service_provider).send_ptl_delivery_request(_challan)
  end
end

# == Schema Information
#
# Table name: transport_order_extensions
#
#  id                                   :integer          not null, primary key
#  transport_order_id                   :integer
#  gps_device_id                        :integer
#  current_location_string              :string(256)
#  creator_id                           :integer
#  updater_id                           :integer
#  created_at                           :datetime
#  updated_at                           :datetime
#  compute_charges                      :boolean          default(TRUE)
#  last_event_type                      :string(255)
#  last_event_description               :string(255)
#  consolidate                          :boolean          default(FALSE)
#  draft                                :boolean          default(FALSE)
#  multi_invoice                        :boolean          default(FALSE)
#  is_market_vehicle                    :boolean          default(FALSE)
#  pickup_additional_kms                :integer
#  delivery_additional_kms              :integer
#  delivered_through                    :string(255)
#  trip_notes                           :string(255)
#  appointment_slot_id                  :integer
#  appointment_slot_date                :date
#  pickup_attempt_reason_code_id        :integer
#  pickup_attempt_count                 :integer
#  delivery_attempt_count               :integer
#  gps_distance                         :decimal(12, 3)
#  is_cod_payment_received              :boolean          default(FALSE)
#  cod_payment_mode                     :string(255)
#  cod_payment_reference                :string(255)
#  google_computed_distance             :decimal(12, 3)
#  reason_for_canceling_text            :string(255)
#  invoice_eligible_date                :datetime
#  last_successful_reconciliation_date  :datetime
#  last_successful_reconciliation_state :string(30)
#  delivery_ref1                        :string(255)
#  delivery_ref1_type                   :string(255)
#  delivery_ref2                        :string(255)
#  delivery_ref2_type                   :string(255)
#  total_hours_ran                      :decimal(12, 3)
#  over_time_in_hours                   :decimal(12, 3)
#  gps_trip_id                          :string(255)
#  delivery_deviation_distance          :decimal(12, 3)
#  pickup_deviation_distance            :decimal(12, 3)
#  ops_reference                        :string(255)
#  gst_number                           :string(255)
#  manage_by_facility_id                :integer
#  pickup_service_lane_id               :integer
#  delivery_service_lane_id             :integer
#  delivery_attempt_reason_code_id      :integer
#  consignment_type                     :string(255)
#  volume_updated_manually              :boolean
#  pickedup_through                     :string(255)
#  pickup_distance                      :decimal(12, 3)
#  delivery_distance                    :decimal(12, 3)
#  consignor_lat_lng                    :string(255)
#  consignee_lat_lng                    :string(255)
#  vendor_pan_number                    :string(255)
#  delivery_verification_code           :string(16)
#  driver_mobile_number                 :string(20)
#  farthest_consignee_lat_lng           :string(255)
#  return_reason_code_id                :integer
#  return_facility_id                   :integer
#  risk_at                              :string(25)
#
