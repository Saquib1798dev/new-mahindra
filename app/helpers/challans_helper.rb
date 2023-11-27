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
#  extn_attrs                           :binary(16777215)
#  archive                              :boolean          default(FALSE)
#  is_closed                            :boolean
#  volume_measure                       :string(10)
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
#

module ChallansHelper
  def document_type(obj)
    case obj
    when VehicleOrder then 'vehicle_order'
    when Challan      then 'challan'
    else 'lr'
    end
  end

  def challan_consignment_summary(challan, consignment)

    str = safe_empty_string
    if challan && ![challan.consignor_city, challan.consignee_city].include?('MULTIPLE')
      str += ["#{challan.consignor_city}", "#{challan.consignee_city}"].safe_join_for_html(" &raquo; ")
    elsif consignment
      str += ["#{consignment.consignor_city}", "#{consignment.consignee_city}"].safe_join_for_html(" &raquo; ")
    end

    if consignment
      str += "/ #{consignment.weight} #{consignment.weight_measure}"
      if consignment.is_a?(Lr)
        str = str + "/ #{consignment.number_of_pieces}"
      end
      if consignment.is_full_load && consignment.truck_category.present?
        str = str + "/ " + " (#{consignment.provided_service_option.try(:name)} - #{consignment.truck_category.name})"
      end
    end
    # Show truck details if ftl..
    str
  end

  def go_back_link_for_challan(requestable, default_path)
    if requestable.is_a?(Manifest)
      manifest_path(requestable)
    elsif requestable.is_a?(VehicleOrder)
      procurement_challan_path(requestable.response.id, requestable.id)
    elsif requestable.is_a?(Lr)
      consignment_path(requestable)
    else
      default_path
    end
  end

  def select_challan_vehicle_availability(response, form, attribute_name='vehicle_number', vehicle=nil)
    if vehicle.present?
      content_tag(:b, vehicle.registration_number) + form.hidden_field(attribute_name.to_sym, value: vehicle.registration_number)
    else
      form.autocomplete_field(attribute_name.to_sym, '/auto_completes/vehicle', update_elements:{id: '#vehicle_id',
                                                                                                 engine_number: '#attr_engine_number',
                                                                                                 chasis_number: '#attr_chasis_number',
                                                                                                 permit_number: '#attr_permit_number',
                                                                                                 insurance_number: '#attr_insurance_number',
                                                                                                 insurance_with: '#attr_insurance_with',
                                                                                                 gps_device_id: '#gps_device_id',
                                                                                                 driver_id: '#driver_id',
                                                                                                 driver_number: '#driver_number',
                                                                                                }, id: 'vehicle_number', 'min-length' => 6)
    end
  end

  def can_edit_challan_charge?(document=nil)
    case document
    when Lr
      (shipper? && has_privilege?(:edit_lr_charges))  || (service_provider? && has_privilege?(:edit_procurement_lr_charges))
    when AttachedVehicleOrder 
      (shipper? && has_privilege?(:edit_vehicle_order_charges))  || (service_provider? && has_privilege?(:edit_procurement_vehicle_order_charges))
    else
      (shipper? && has_privilege?(:edit_challan_charges))  || (service_provider? && has_privilege?(:edit_procurement_challan_charges))
    end
  end

  def can_view_challan_charge?
    (shipper? && permitted_to?(:view, :charges))  || (service_provider? && permitted_to?(:view_charges, :challans))
  end

  def show_challans_charges_link(challan)
    chargeable = if challan.attached_vehicle_order.present?
                   challan.attached_vehicle_order
                 else
                   challan
                 end
    return nil if challan.canceled?
    return nil unless chargeable.automatic_charge_computation_required?
    if can_edit_challan_charge?(chargeable) && chargeable.edit_charge?
      link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Edit Charges', :class => 'tipsy_tag') , multi_edit_charges_path(chargeable_params(chargeable))
    elsif can_view_challan_charge?
      link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Show Charges', :class => 'tipsy_tag') , multi_show_charges_path(chargeable_params(chargeable))
    end
  end

  def show_challans_charges_from_total_charge(challan = nil)
    return nil unless challan.present?
    chargeable = challan
    return nil unless chargeable.automatic_charge_computation_required?
    if can_edit_challan_charge?(chargeable) && chargeable.edit_charge?
      link_to two_digit_precision(chargeable.total_charge), multi_edit_charges_path(chargeable_params(chargeable))
    elsif can_view_challan_charge?
      link_to two_digit_precision(chargeable.total_charge), multi_show_charges_path(chargeable_params(chargeable))
    end
  end

  def challan_charge_is_aplicable(challan = nil)
    return false unless challan.present?
    chargeable = challan
    return false unless chargeable.automatic_charge_computation_required?
    return true
  end

  def show_challans_payments_link(challan)
    chargeable = if challan.attached_vehicle_order.present?
                   challan.attached_vehicle_order
                 else
                   challan
                 end
    return nil if challan.holds.present?
    return nil if challan.canceled?
    return nil unless chargeable.automatic_charge_computation_required?
    if (has_privilege?(:manage_payments) || has_privilege?(:record_payments)) && chargeable.edit_charge?
      link_to image_tag('payment.png', :alt => 'Payment', :title => 'Record Payment', :class => 'tipsy_tag'), show_advance_paid_charges_path(chargeable_params(chargeable).merge(:type => params[:controller]))
    elsif has_privilege?(:manage_payments) || has_privilege?(:record_payments)
      link_to image_tag('payment.png', :alt => 'Payment', :title => 'Show Payments', :class => 'tipsy_tag'), show_advance_paid_charges_path(chargeable_params(chargeable))
    end
  end

  def show_challans_create_lr_link(response, challan)
    if challan.present? && response.present?  && ((challan.created? && has_privilege?(:create_consignment_from_challan)) || (challan.dispatched? && current_user.has_privilege?(:can_create_consignments_dispatched_challan)))
      if challan.can_create_lr? 
        link_to(image_tag("create_lr.png", :alt => "Create LR", :title => "Create consignment", :class => 'tipsy_tag'), create_lr_procurement_challan_path(response.id, challan.id))
      elsif challan.can_create_trip_lr?
        link_to(image_tag("create_multi_lr.png", :alt => "Add LR to Trip", :title => "Add consignment to trip", :class => 'tipsy_tag'), create_trip_lr_procurement_challan_path(response.id, challan.id))
      end
    end
  end

  def show_challans_add_lr_link(response, challan)
    if challan.present? && response.present?  && challan.created? && has_privilege?(:add_consignment_from_challan)
      if challan.can_create_lr? || challan.can_create_trip_lr?
        link_to(image_tag("add.png", :alt => "Add LR", :title => "Add consignment", :class => 'tipsy_tag'), add_lr_form_procurement_challan_path(response.id, challan.id))
      end
    end
  end

  def show_add_attached_vehicle_link(response, challan)
    if challan.is_a?(Challan) && challan.edit_charge? && has_privilege?(:procure_against_consignment)
      link_to(image_tag("truck_attached_large.png", :alt => "Attached Vehicle", :title => "Attached Vehicle", :class => 'tipsy_tag'), fetch_attached_vehicles_procurement_challan_path(response.id, challan.id))
    end
  end

  def attached_vehicle_icon_if_present(challan)
    if challan.attached_vehicle_id.present? && challan.can_view_attached_vehicle(current_user)
      link_to attached_vehicle_path(challan.attached_vehicle_id) do
        image_tag("truck_attached16.png", alt: 'attached', title: 'Attached Vehicle', class: 'tipsy_tag')
      end
    end
  end

  def show_schedule_icon(response, challan)
    if challan.is_a?(Challan) && response.present?
      facebox_link_to(image_tag("round-clock.png", alt: 'Schedule', title: 'Schedule', id: 'schedule', class: 'tipsy_tag'),
                      url: schedule_procurement_challan_path(response.id, challan.id),
                      method: :get)
    end
  end

  def show_trip_details_icon(response, challan)
    if challan.is_a?(Challan) && response.present?
      facebox_link_to(image_tag("time.png", alt: 'Trip details', title: 'Trip details', id: 'trip_details', class: 'tipsy_tag'),
                      url: trip_details_procurement_challan_path(response.id, challan.id),
                      method: :get)
    end
  end

  def show_vhc_field?(document, attached_vehicle)
    requestable = document.try(:requestable)
    attached_vehicle.blank? && requestable.present? && requestable.is_a?(Lr) && requestable.is_full_load? && requestable.outsourced? 
  end

  def dont_show_lr_field?(document)
    requestable = document.try(:requestable)
    requestable.present? && (requestable.is_a?(Lr) || requestable.is_a?(Manifest)) && !requestable.is_full_load?
  end

  def get_lat_lng(coordinate)
    return "" if coordinate.blank?
    [coordinate.try(:lat_f).try(:round, 4), coordinate.try(:lng_f).try(:round, 4)].join("/")
  end

  def get_stop_type_desc(stop_type)
    stop_type.presence && Challan::STOP_TYPE_DESC_HASH[stop_type] || stop_type
  end

  def email_challan_link(document)
    if current_user.has_privilege?('email_challan') && document.confirmed? && !document.canceled?
        facebox_link_to image_tag("message.png", :alt => 'Email', :title => 'Email Challan', :class => 'tipsy_tag', :id => 'challan_email'), :url => email_form_challan_path(procurement_id:  params[:procurement_id], id: params[:id]), :method => :get
    end
  end

   def can_view_request?(request, current_company_id)
      request.try(:requester_id) == current_company_id || request.service_provider_id == current_company_id
   end

   def can_edit_pan_number?(document)
    document.invoice.blank? || document.invoice.try(:editable?)
   end

   def get_fleet_owner_from_market_vehicle(document)
    return unless document.is_a?(Challan)

    mva = MarketVehicleAuth.find_by_request_id_and_response_id(document.request.id, document.response.id)
    mva.present? ? mva.fleet_owner : nil
   end
end
