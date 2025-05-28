class TripOrder < TransportOrder
  PAYMENT_MODE    = [TO_BILL, FOC]
  has_one :manifest
  has_many :lrs, through: :manifest
  has_many :charge_line_items, as: :chargeable, dependent: :destroy
  belongs_to :invoice


  def self.transfer_lrs_charges_to_trip_order!(manifest, dispatch_date=Time.current, state=TransportOrder::DISPATCHED)
    # return unless manifest.challan.present? && manifest.shipper_ids.size == 1
    if manifest&.lane&.shipper_id.present?
      raise ShipxException.new("Unable to create trip order", self) unless manifest&.challan.present? && manifest&.shipper_ids.size == 1
    elsif manifest&.lane&.company_group_id.present?
      raise ShipxException.new("Unable to create trip order", self) unless manifest&.challan.present?
    end
    # in order to qualify for Trip level billing, manifest must belong
    # to a single Shipper

    TripOrder.transaction do
      manifest.lock!
      Manifest.find(manifest.id).transfer_lrs_charges_to_trip_order!(dispatch_date, state)
    end
  end

  def change_payment_mode!(to_payment_mode, _reason_code, _reason_notes, current_user=nil)
    to_payment_mode = to_payment_mode.presence || payment_mode
    event_desc = "Payment Mode for trip order updated from #{TransportOrder.payment_mode_display(payment_mode_was)} to #{TransportOrder.payment_mode_display(to_payment_mode)}"
    event_desc += ": #{_reason_code} (#{_reason_notes})" if (_reason_code.present? || _reason_notes.present? )
    TripOrder.transaction do
      manifest&.create_general_event({description: event_desc})
      super(to_payment_mode, _reason_code, _reason_notes, current_user)
    end
  end


  def contents
    self.manifest&.contents
  end

  def chargeable_list
    if attached_vehicle_order.present?
      [attached_vehicle_order]
    elsif automatic_charge_computation_required?
      [self]
    else
      []
    end
  end

  # def weight_in_tonnes
  #   manifest.try(:total_weight_in_tonnes).to_f
  # end

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("weight_in_#{uom}") {
      manifest.try("weight_in_#{uom}").to_f
    }

    define_method("volumetric_weight_in_#{uom}") { |in_wt_per_cft = nil|
      manifest.try("volumetric_weight_in_#{uom}", in_wt_per_cft).to_f
    }

    define_method("chargable_weight_in_#{uom}") { |in_wt_per_cft = nil|
      manifest.try("chargable_weight_in_#{uom}", in_wt_per_cft).to_f
    }

  end

  Request::ROAD_VOLUME_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("volume_in_#{uom}") {
      manifest.try("volume_in_#{uom}".to_sym).to_f
    }
  end

  def actual_chargeable_weight_in_tonnes
    manifest.try(:actual_chargeable_weight_in_tonnes).to_f
  end

  def actual_chargeable_weight_in_kgs
    manifest.try(:actual_chargeable_weight_in_kgs).to_f
  end

  def eway_bill
    ""
  end

  def sub_rateables
    manifest.lrs
  end

  def destination_facility_category_ids
    manifest.destination_facility_category_ids
  end

  def origin_facility_category_ids
    manifest.origin_facility_category_ids
  end

  def actual_chargeable_weight_in_lbs
    manifest.try(:actual_chargeable_weight_in_lbs).to_f
  end

  def assign_service_lane
    # nothing to do
  end

  def product_category_ids
    manifest.try(:product_category_ids)
  end

#  def mark_spot_vehicle_if_adhoc
#    if  self.manifest.adhoc?
#        toe = self.build_or_fetch_transport_order_extension({is_market_vehicle: true})
#        toe.save!
#    end
#  end

  def invoice_trigger_state
    return @invoice_trigger_state unless @invoice_trigger_state.nil?
    @invoice_trigger_state = manifest.invoice_trigger_state if !canceled?
    @invoice_trigger_state
  end

  def pod_applicable?
    manifest&.pod_applicable?
  end

  def summary_with_delivery
    if self.manifest.challan.present?
      self.manifest.challan.summary_with_delivery
    else
      "Trip# #{self.manifest.number}"
    end
  end

  def line_item_unit_type
    manifest.line_item_unit_type
  end
  
  def distance
    manifest.try(:distance)
  end

  def distance_with_no_precision
    distance.present? ? distance.round : 0
  end

  def tax_line_item_required?
     return false if invoice.try(:tax_exempt?)
     invoice_provided_service = invoice.try(:invoice_provided_service_option).try(:provided_service)
     invoice_provided_service.present? ?  invoice_provided_service.service_tax_exempt? ? false : true  : contract.present? ? contract.is_taxable? : !provided_service.service_tax_exempt?
  end

  def challan_consignee_city
    if self.manifest.challan.present?
      self.manifest.challan.consignee_city
    else
      self.consignee_city
    end
  end

  def procurement_challans
    challans = []
    challans << manifest.challan if manifest.challan.present?
    challans.compact.sort_by(&:id)
  end

  def apply_cost_plus_charges?
    true if delivered? && is_cost_plus_model && edit_charge?
  end

  def record_cost_plus_charges_offline
    if apply_cost_plus_charges?
      if SidekiqWorker.is_worker_active?(RecordCostPlusChargesWorker)
        Rails.logger.info("TripOrder---record_cost_plus_charges_offline---RecordCostPlusChargesWorker---")
        RecordCostPlusChargesWorker.perform_async(self.id, self.class.name)
      else
        Rails.logger.info("TripOrder---record_cost_plus_charges_offline---DelayedJob---")
        self.send_later(:record_cost_plus_charges)
      end
    end
  end

  def record_cost_plus_charges
    return unless apply_cost_plus_charges?

    cost_plus_charge_lines = charge_line_items.select(&:apply_cost_plus?)
    return if cost_plus_charge_lines.blank? || procurement_challans_with_weighting.blank?

    cost_plus_factor = 1 + (contract.cost_plus_percentage/100.0)
    total_charge_added = 0.0

    Lr.transaction do
      cost_plus_charge_lines.each do |cl|
        procurement_challans_with_weighting.each do |challan, weight|
          additional_charge = challan.charge_for(cl.description).to_f * weight
          additional_charge *= cost_plus_factor if cl.apply_cost_plus_percentage?
          cl.units = 1
          cl.unit_charge += additional_charge
          cl.total_charge += additional_charge
          total_charge_added += additional_charge
        end
        cl.save!
      end

      charge_line_items.select(&:recompute_after_cost_plus?).each do |cl|
        next unless cl.rating_rule.present?
        cl.units = cl.rating_rule.rateable_units(self)
        new_charge, _contents = cl.rating_rule.rate(self).to_f
        total_charge_added += new_charge - cl.total_charge.to_f
        cl.total_charge = new_charge
        cl.save!
      end

      total_charge_added += recompute_tax!(charge_line_items)
      self.total_charge += total_charge_added
      save!
    end
  end

  def procurement_challans_with_weighting
    # returns of format [challan, factor] where factor indicates how much of charge to be considered for cost plus
    Array.new.tap do |challans|
      to = manifest.challan if manifest.challan.present?
      challans << [to, 1] if to.present? && !to.canceled? && to.total_charge.to_f > 0
    end
  end

  def vehicle_number
    manifest.try(:vehicle_number)
  end

  def service_name
    manifest.try(:service_option).try(:full_name)
  end

  def truck_category_name
    manifest.try(:truck_category).try(:name)
  end

  def consignment_value
    manifest.try(:consignment_value)
  end

  def delivery_ba_name
    manifest.challan.try(:service_provider_name)
  end

  def reference_number
    manifest.try(:reference_number)
  end

  def indent_reference_number
    manifest.try(:from_challan).try(:indent_reference_number)
  end

  def transport_order_reference
    "#{manifest.try(:number)}"
  end

  def lr_count
    manifest.try(:lr_count).presence || 0
  end

  def additional_stops
    manifest.try(:additional_stops).presence || 0
  end

  def transaction_date
    dispatch_date.presence || manifest.try(:dispatch_time).presence || created_at || Time.current
  end

  def chargable_response_id
    chargable_response.try(:id)
  end

  def chargable_response
    pickup_request = manifest.try(:from_challan).try(:requestable)
    pickup_request.booked_response if pickup_request.is_a?(Quote)
  end


  def number_of_packages
    manifest.try(:number_of_packages)
  end


  def geoarc_distance
    manifest.try(:challan).try(:geoarc_distance).presence || arc.try(:length)
  end

  def facility_pair_distance
    manifest.try(:facility_pair_distance)
  end

  def google_api_distance
    manifest.try(:google_api_distance)
  end

  def distance_ran
    manifest.try(:challan).try(:distance_ran)
  end

  def received_by_consignee?
    manifest.try(:received_by_consignee?)
  end

  def payment_entity_detail
    "Trip Order: #{manifest&.try(:number).presence || id}"
  end

  def heaviest_load
    return @heaviest_load  if @heaviest_load.present?
    @heaviest_load = manifest.try(:heaviest_load).presence || self
  end

  def provision_details_reversal_for_child
    _lrs = self.lrs.select{|lr| lr.active_revenue_provision_detail.present? }
    return if _lrs.blank?
    _lrs.map(&:close_provision)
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
#
# Indexes
#
#  idx_transport_orders_on_sp_current_location               (service_provider_id,current_location_facility_id)
#  index_transport_orders_on_consignor_company_id            (consignor_company_id)
#  index_transport_orders_on_invoice_id                      (invoice_id)
#  index_transport_orders_on_invoice_number                  (invoice_number)
#  index_transport_orders_on_parent_lr_id                    (parent_lr_id)
#  index_transport_orders_on_request_id                      (request_id)
#  index_transport_orders_on_service_provider_id_and_number  (service_provider_id,number)
#  index_transport_orders_on_shipper_id_and_number           (shipper_id,number)
#  index_transport_orders_on_tracking_hash                   (tracking_hash)
#
