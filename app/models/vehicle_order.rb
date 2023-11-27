class VehicleOrder< Challan

  before_create      :assign_data_from_requestable
  before_validation  :generate_and_set_vo_number, on: :create

  def build_new_procurement_request
      self.build_procurement_request(:requester_id              => service_provider_id,
                                     :truck_category_id         => truck_category_id,
                                     :truck_size_id             => truck_category.try(:truck_size_id),
                                     :truck_type_id             => truck_category.try(:truck_type_id),
                                     :number_of_trucks_required => 1,
                                     :distance                  => distance,
                                     :weight                    => weight,
                                     :weight_measure            => weight_measure,
                                     :weight_updated_manually   => true,
                                     :is_full_load              => service.is_full_load,
                                     :consignor_company_id      => consignor_company_id,
                                     :consignor_company_name    => consignor_company_name,
                                     :consignee_company_id      => consignee_company_id,
                                     :consignee_company_name    => consignee_company_name,
                                     :ready_for_pickup_at       => transaction_date,
                                     :service_option_id         => provided_service_option.try(:service_option_id)
                                    ).tap do |pr|

      o_facility = (dispatched? && current_location_facility.presence) || consignor_address.presence
      pr.origin_facility_id = o_facility.try(:facility_for, service_provider_id, check_city=true).try(:id)

      unless pr.origin_facility_id
        pr.pickup_area  = "#{consignor_address_line3} [#{consignor_pin}]"
        pr.origin_input = "#{consignor_city}, #{consignor_state}"
      end

      pr.destination_facility_id = consignee_address.try(:facility_for, service_provider_id, check_city=true).try(:id)

      unless pr.destination_facility_id
        pr.delivery_area     = "#{consignee_address_line3} [#{consignee_pin}]"
        pr.destination_input = "#{consignee_city}, #{consignee_state}"
      end
      pr.consignor_company_name = consignor_company_name if pr.origin_facility_id.blank?
      pr.consignee_company_name = consignee_company_name if pr.destination_facility_id.blank?
    end
 end

  def is_procured?
    procurement_request.present? && procurement_request.is_booked?
  end

  def can_be_dispatched?
    !dispatched? && !delivered? && secondary_transport_orders.present?
  end

  def can_reassign_procurement?(user)
    procurement_request.try(:is_booked) && !dispatched? && !delivered?
  end

  def document_types(current_company_id, ignore_status_check=false)
    _document_types = Attachment.document_types_for(['Lr', 'Vehicle'],current_company_id).uniq

    unless ignore_status_check
      _document_types = _document_types.reject { |dt| [Attachment::POD_DOCUMENT_TYPE].include?(dt) } if (!delivered? && !rto?) || pod_attachment.present?
      _document_types = _document_types.reject { |dt| [Attachment::EPOD_DOCUMENT_TYPE].include?(dt) } if (!delivered? && !rto?) || epod_received?
      _document_types = _document_types.reject { |dt| [Attachment::POD_DOCUMENT_BACKSIDE].include?(dt) } if !delivered? && !rto?
    end

    if request.present?
      additional_types = Documentation.get_form_numbers_for(request.documentation_ids)
      _document_types +=  additional_types if additional_types.present?
    end

    _document_types
  end

  def weight_utilized
    requestable.weight_utilized
  end

  def weight_capacity
    requestable.weight_capacity
  end

  def transport_order_reference
    "VO #{number}"
  end

  def all_events(user)
    evnts = events.select{|e| e.event_master_record.present? && e.event_master_record.entity_type == VehicleOrder.name}
    evnts.push(*fetch_challan_events)
    delivery_event = evnts.detect { |e| e.event_type == Event::DELIVERED }
    evnts = evnts.reject { |e| Lr::INTERNAL_DISPLAY_EVENT_TYPES.include?(e.event_type) && e.occurred_at > delivery_event.occurred_at } if delivery_event.present?
    evnts.sort_by(&:occurred_at)
  end

  def fetch_challan_events
    copiable_events(event_types = Lr::EXTERNAL_TRACKING_EVENT_TYPES)
  end

  def copiable_events(event_types=[])
    return [] if event_types.blank? || challan.blank?
    challan.events.select{|e| event_types.include?(e.event_type)}
  end

  def selectable_event_types
    EventMasterRecord.selectable_by_type('VehicleOrder').where(name: eligible_event_types)
  end

  # include other attachments if needed in future
  def all_attachments
    (all_pod_attachments).select(&:present?).uniq
  end

  def all_pod_attachments(additional_types = [])
    self.attachments + requestable.attachments
  end

  def challan
    secondary_transport_orders.last
  end

  def pickup_vehicle_number
    challan.try(:pickup_vehicle_number )
  end

  def driver1
    challan.try(:driver1)
  end

  def driver2
    challan.try(:driver2)
  end

  def create_cost_revenue_for_requestable(obj=self,challan_percentage=1)
    return nil unless requestable.present?
    return unless automatic_charge_computation_required? || attached_vehicle_order_id.present?
    if requestable.is_a?(Lr)
        revenue_contributer = requestable.attached_vehicle_order.presence || requestable
        obj.create_cost_revenue(revenue_contributer, (100*challan_percentage))
    elsif requestable.is_a?(Manifest)
      provided_vehicle_avo = parent_lrs.map { |lr| lr.attached_vehicle_order }.compact.first
      if provided_vehicle_avo.present?
        obj.create_cost_revenue(provided_vehicle_avo, (100*challan_percentage))
      elsif requestable.trip_order.present?
        obj.create_cost_revenue(requestable.trip_order, (100*challan_percentage))
      else
        requestable.create_cost_revenue(obj, challan_percentage)
      end
    end
  end

  def vehicle_number
    return nil unless challan.present?
    challan.vehicle_number.presence
  end

  def delivery_ba_name
    challan.try(:service_provider_name)
  end

  def outsourced_from_lr_id
    requestable.present? && requestable.is_a?(Lr) ? requestable.id : nil
  end

  def outsourced_from_lr
    requestable.present? && requestable.is_a?(Lr) ? requestable : nil
  end

  private

  def assign_data_from_requestable
    if requestable.is_a?(Lr)
      self.assign_attributes(service_name: requestable.try(:service_name),
                             consignee_name: requestable.try(:consignee_name),
                             consignor_name: requestable.try(:consignor_name),
                             ready_for_pickup_at: requestable.try(:ready_for_pickup_at))
    end
  end

  def generate_and_set_vo_number
    self.number = "#{ShipxConfig::DEFAULT_LR_PREFIX}#{rand(999999).to_s + Time.current.to_i.to_s}"
  end
end

# == Schema Information
#
# Table name: transport_orders
#
#  id                                   :integer          not null, primary key
#  number                               :string(50)
#  is_full_load                         :boolean
#  notes                                :text
#  response_id                          :integer
#  service_provider_pickup_contact_id   :integer
#  service_provider_delivery_contact_id :integer
#  vehicle_id                           :integer
#  driver1_id                           :integer
#  driver2_id                           :integer
#  loading_supervisor_id                :integer
#  pickup_reported_by                   :string(100)
#  vehicle_arrived_at                   :datetime
#  loading_finished_at                  :datetime
#  pickup_notes                         :text
#  pickup_location                      :string(100)
#  delivered_by_driver_id               :integer
#  delivered_by_vehicle_id              :integer
#  delivered_at_location                :string(100)
#  is_damaged                           :boolean
#  is_shortage                          :boolean
#  delivery_notes                       :text
#  delivered_to_contact_name            :string(100)
#  delivery_reported_by                 :string(100)
#  delivered_at                         :datetime
#  vehicle_arrived_at_destination_at    :datetime
#  creator_id                           :integer
#  updater_id                           :integer
#  created_at                           :datetime
#  updated_at                           :datetime
#  request_id                           :integer
#  state                                :string(20)
#  consignor_address_id                 :integer
#  consignee_address_id                 :integer
#  is_pickup_from_door                  :boolean
#  is_drop_to_door                      :boolean
#  weight                               :decimal(12, 3)
#  weight_measure                       :string(255)
#  payment_mode                         :string(255)
#  truck_category_id                    :integer
#  serving_facility_at_origin_id        :integer
#  serving_facility_at_destination_id   :integer
#  base_charge                          :decimal(12, 3)
#  gc_or_lr_charge                      :decimal(12, 3)
#  service_charge                       :decimal(12, 3)
#  total_charge                         :decimal(12, 3)
#  service_provider_id                  :integer
#  distance                             :decimal(12, 3)
#  consignor_company_id                 :integer
#  consignor_company_name               :string(150)
#  consignor_address_line1              :string(255)
#  consignor_address_line2              :string(255)
#  consignor_city                       :string(50)
#  consignor_state                      :string(50)
#  consignor_pin                        :string(8)
#  consignor_name                       :string(100)
#  consignor_email                      :string(50)
#  consignor_phone                      :string(20)
#  consignee_company_id                 :integer
#  consignee_company_name               :string(150)
#  consignee_address_line1              :string(255)
#  consignee_address_line2              :string(255)
#  consignee_city                       :string(50)
#  consignee_state                      :string(50)
#  consignee_pin                        :string(8)
#  consignee_name                       :string(100)
#  consignee_email                      :string(50)
#  consignee_phone                      :string(20)
#  shipper_id                           :integer
#  consignor_address_line3              :string(255)
#  consignee_address_line3              :string(255)
#  is_pickup_recorded                   :boolean
#  creator_shipper_facility_id          :integer
#  service_name                         :string(20)
#  provided_service_option_id           :integer
#  invoice_number                       :string(1000)
#  type                                 :string(20)
#  fleet_owner                          :string(50)
#  fleet_owner_contact                  :string(100)
#  number_of_stops                      :integer
#  dispatch_date                        :datetime
#  due_date                             :datetime
#  reason_for_canceling                 :integer
#  reason_for_canceling_additional_text :string(255)
#  ready_for_pickup_at                  :datetime
#  original_eta                         :datetime
#  service_id                           :integer
#  consignment_value                    :decimal(12, 3)
#  rating_rule_id                       :integer
#  contract_id                          :integer
#  is_rate_copied_from_response         :boolean
#  invoice_id                           :integer
#  lane_id                              :integer
#  current_location_facility_id         :integer
#  volume                               :decimal(12, 3)
#  weight_per_cft                       :decimal(12, 3)
#  mediator_id                          :integer
#  number_of_pieces                     :string(20)
#  lr_contents_count                    :integer          default(0)
#  is_secondary                         :boolean          default(FALSE)
#  current_eta                          :datetime
#  tracking_hash                        :string(21)
#  seal_number                          :string(20)
#  seal_broken                          :boolean
#  parent_lr_id                         :integer
#  receiving_dock_location              :string(255)
#  shipping_dock_location               :string(255)
#  from_challan_id                      :integer
#  weight_updated_manually              :boolean
#  pending_charge_updates               :boolean
#  service_lane_id                      :integer
#  last_known_transit_point_id          :integer
#  advance_hire_percentage              :decimal(12, 3)
#  consignee_country_code               :string(2)
#  consigonor_country_code              :string(2)
#  ref1                                 :string(255)
#  ref2                                 :string(255)
#  pickup_expected_at                   :datetime
#  reason_for_delay                     :integer
#  reason_for_delay_text                :string(255)
#  volumetric_weight_input              :decimal(12, 3)
#  volumetric_weight_input_measure      :string(255)
#  attached_vehicle_id                  :integer
#  distance_ran                         :decimal(12, 3)
#  odometer_start                       :decimal(12, 3)
#  odometer_end                         :decimal(12, 3)
#  extra_hours                          :decimal(12, 3)
#  outsourced_from_lr_id                :integer
#  print_count                          :integer          default(0)
#  package_print_count                  :integer          default(0)
#  reason_for_delay_code_id             :integer
#  last_event_at                        :datetime
#  attached_vehicle_order_id            :integer
#  volume_measure                       :string(10)
#  extn_attrs                           :binary(16777215)
#  archive                              :boolean          default(FALSE)
#  delivery_ref1                        :string(255)
#  delivery_ref2                        :string(255)
#  delivery_ref1_type                   :string(255)
#  delivery_ref2_type                   :string(255)
#
# Indexes
#
#  idx_transport_orders_on_sp_current_location               (service_provider_id,current_location_facility_id)
#  index_transport_orders_on_consignee_address_id            (consignee_address_id)
#  index_transport_orders_on_consignor_address_id            (consignor_address_id)
#  index_transport_orders_on_consignor_company_id            (consignor_company_id)
#  index_transport_orders_on_invoice_id                      (invoice_id)
#  index_transport_orders_on_invoice_number                  (invoice_number)
#  index_transport_orders_on_parent_lr_id                    (parent_lr_id)
#  index_transport_orders_on_request_id                      (request_id)
#  index_transport_orders_on_service_provider_id_and_number  (service_provider_id,number)
#  index_transport_orders_on_shipper_id_and_number           (shipper_id,number)
#  index_transport_orders_on_tracking_hash                   (tracking_hash)
#  index_transport_orders_on_vehicle_id                      (vehicle_id)
#
