class SuppServiceOrderBill < TransportOrder
  has_one     :supplementary_service_order_for_customer_bill, class_name:'SupplementaryServiceOrder', foreign_key: :customer_supplementary_service_order_bill_id
  has_one     :supplementary_service_order_for_vendor_bill, class_name:'SupplementaryServiceOrder', foreign_key: :vendor_supplementary_service_order_bill_id
  has_many    :revision_request_headers,  as: :entityable,  dependent: :destroy

  TO_BILL = "to_bill"
  PAYMENT_MODE =[TO_BILL, FOC]

  validates_presence_of       :provided_service_option

  def invoice_trigger_state
    return Contract::WHEN_TO_INVOICE_OPTION_DELIVERED if delivered?
  end

  def transport_order_reference
    supplementary_service_order&.transport_order_reference
  end

  def bill_reference
    number.presence || transport_order_reference
  end

  def supplementary_service_order
    supplementary_service_order_for_customer_bill || supplementary_service_order_for_vendor_bill
  end

  def customer_bill?
    supplementary_service_order_for_customer_bill.present? 
  end

  def vendor_bill?
    supplementary_service_order_for_vendor_bill.present?
  end

  def product_category_ids
    # No product category ids available today
    []
  end

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("weight_in_#{uom}") {
      decimal_value_from_provided_for("weight_in_#{uom}")
    }

    define_method("volumetric_weight_in_#{uom}") { |in_wt_per_cft = nil|
      decimal_value_from_provided_for("volumetric_weight_in_#{uom}", in_wt_per_cft)
    }

    define_method("chargable_weight_in_#{uom}") { |in_wt_per_cft = nil|
      decimal_value_from_provided_for("chargable_weight_in_#{uom}", in_wt_per_cft)
    }
  end

  Request::ROAD_VOLUME_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("volume_in_#{uom}") {
      decimal_value_from_provided_for("volume_in_#{uom}")
    }
  end

  def supplementary_service_provided_for_type
    (supplementary_service_order.try(:provided_for_type) == "TransportOrder") ? "LR" : supplementary_service_order.try(:provided_for_type)
  end

  def supplementary_service_provided_for_number
    service_order_provided_for.number if service_order_provided_for.respond_to?(:number)
  end

  def supplementary_service_provided_for_id
    service_order_provided_for.try(:id)
  end

  def cancel!
    return if canceled?
    self.state = TransportOrder::CANCELED
    self.invoice_id = nil
    revision_request_headers.map(&:destroy) if revision_request_headers
    self.save!
  end

  def canceled?
    self.state == TransportOrder::CANCELED
  end

  def tax_line_item_required?
    #provided service tax exempt is not implemented for supplementary provided service today. 
     return false if invoice.try(:tax_exempt?)
     invoice_provided_service = invoice.try(:invoice_provided_service_option).try(:provided_service)
     invoice_provided_service.present? ?  invoice_provided_service.service_tax_exempt? ? false : true  : contract.present? ? contract.is_taxable? : !provided_service.service_tax_exempt?
  end

  def mark_for_invoicing!
    self.state = TransportOrder::DELIVERED
    self.save!
  end

  def summary_with_delivery
    ref = customer_bill? ? supplementary_service_order&.customer_reference : supplementary_service_order&.vendor_reference
    summary = supplementary_service_order&.summary.to_s
    summary += "/ #{ref}" if ref.present?
    summary
  end

  def freight_charge
    supplementary_service_order&.provided_for.respond_to?(:freight_charge) ? supplementary_service_order&.provided_for&.freight_charge : 0
  end

  # Suppl Service Order has no freight
  def actual_freight_charge
    0
  end

  def total_charge_minus_tax_for_rating
    supplementary_service_order&.provided_for.respond_to?(:total_charge_minus_tax) ? supplementary_service_order.provided_for&.total_charge_minus_tax : 0
  end

  def consignment_value
    supplementary_service_order&.provided_for.respond_to?(:consignment_value) ? supplementary_service_order&.provided_for&.consignment_value : 0
  end

  def delivery_ba_name
    self.supplementary_service_order&.service_provider_name
  end

  def lr_count
    supplementary_service_order&.provided_for.respond_to?(:lr_count) ? supplementary_service_order&.provided_for&.lr_count : 0
  end

  def units_for_unit_type(unit_type=nil)
    _lines = supplementary_service_order&.supplementary_service_order_lines
    _lines = _lines.select{|so| so.unit_type == unit_type } if unit_type.present? && _lines.present?
    _lines.present? ? _lines.inject(0) { |sum, line| sum + line.units_for_charge.to_f } : 0
  end

  def response
    nil
  end

  def executed_facility_id
    supplementary_service_order&.executed_facility_id
  end

  def facility_id
    supplementary_service_order&.facility_id
  end

  def service_provider_facility
    supplementary_service_order&.facility&.company_id == service_provider_id ? supplementary_service_order&.facility : nil
  end

  def shipper_facility
    supplementary_service_order&.facility&.company_id == shipper_id ? supplementary_service_order&.facility : nil
  end

  def customer_facility
    supplementary_service_order&.customer_facility
  end

  def contents
    return supplementary_service_order&.supplementary_service_order_lines
  end

  def contents_products
    @contents_products ||= contents&.map{|c| c&.service_item}&.uniq
  end

  def contents_service_item_ids
    contents_products.map(&:id)
  end

  def contents_products_categories
    nil
  end

  def transaction_date
    return supplementary_service_order&.transaction_date
  end
  
  def invoice_status
    return 'uninvoiced' unless invoice_id.present?
    #inv = Invoice.find_by_id(invoice_id) if invoice_id.present?
    inv = invoice if invoice_id.present?
    inv.present? ? inv&.status : 'uninvoiced'
  end

  def invoice_shipx_number
    return '' unless invoice_id.present?
    #inv = Invoice.find_by_id(invoice_id) 
    inv = invoice
    inv.present? ? inv&.shipx_reference : '' 
  end

  def service_order_id
    supplementary_service_order&.id
  end

  def service_order_number
    supplementary_service_order&.number
  end

  def service_order_provided_for
    return @service_order_provided_for if @service_order_provided_for_fetched
    @service_order_provided_for_fetched = true
    @service_order_provided_for = supplementary_service_order&.provided_for
  end

  def service_order_provided_for_analytics_entity
    @service_order_provided_for_analytics_entity ||= case service_order_provided_for
                                                      when Manifest then service_order_provided_for.challan
                                                      else service_order_provided_for
                                                      end
  end

  def service_order_provided_for_id
    service_order_provided_for_analytics_entity.id if service_order_provided_for_analytics_entity.present?
  end

  def service_order_provided_for_number
    service_order_provided_for_analytics_entity.number if service_order_provided_for_analytics_entity.respond_to?(:number)
  end

  def service_order_provided_for_type
    case service_order_provided_for_analytics_entity
    when Vehicle then "Vehicle"
    else service_order_provided_for_analytics_entity.type if service_order_provided_for_analytics_entity.respond_to?(:type)
    end
  end

  def self.foc_reason_codes(company_id)
    CategoryCode.code_objects_for("ReasonForMarkingSSOBillAsFOC",company_id).map(&:name).compact
  end

  #To create a cost_revenue association for SO 
  def create_cost_revenue_for_service_order_bill(obj=self,so_percentage=1)
    #create this only for vendor_bills, the relationship will automatically take care of cost 
    #and revenue contributers
    if self.vendor_bill? 
      #delete the existing cost_revenue associations before creating new ones
      self.revenue_contributers.map(&:destroy) if self.revenue_contributers.present?
      revenue_contributer = supplementary_service_order&.customer_supplementary_service_order_bill if supplementary_service_order&.customer_supplementary_service_order_bill.present?
      if revenue_contributer.present?
        obj.create_cost_revenue(revenue_contributer, (100*so_percentage), nil, nil, nil, nil, true) #revenue contributer is the customer bill of SO
      else
        if supplementary_service_order&.provided_for.is_a?(Manifest)
          manifest = supplementary_service_order&.provided_for
           if manifest&.trip_order.present?
              revenue_contributer = manifest.trip_order
              obj.create_cost_revenue(revenue_contributer, (100*so_percentage), nil, nil, nil, nil, true)
           else
            manifest_applicable_lrs = manifest_cost_applicable_lrs(manifest, supplementary_service_order&.facility_id)
            lrs_total_weight = manifest_applicable_lrs.sum(&:weight_in_kgs).to_f
            #divide the cost for each lr by lr weight
            manifest_applicable_lrs.each do |lr|
              obj.create_cost_revenue(lr, (((lr.weight_in_kgs.to_f/lrs_total_weight)*100)*so_percentage), nil, nil, nil, nil, true)
            end
           end
        elsif supplementary_service_order&.provided_for.blank?
          cost_contributor_map = get_extended_cost_contributor_map(obj) # {tr_id_1: weight_1, tr_id_2: weight_2, ...}
          total_weight = cost_contributor_map.values.map(&:to_f).sum
          return unless total_weight > 0
          _cost_contributors = find_and_validate_cost_contributors(cost_contributor_map.keys)
          cost_contributor_map.each do |tr_id, weight|
            to = _cost_contributors.detect { |cc| cc.id == tr_id.to_i }
            obj.create_cost_revenue(to, (((weight.to_f/total_weight)*100)*so_percentage), nil, nil, nil, nil, true)
          end
        else
        #check for associated lrs when there are no customer bills
        revenue_contributer = supplementary_service_order&.provided_for if supplementary_service_order&.provided_for.is_a?(Lr)
        #check for trips associated with this lr and make cost revenue association with the trip or the lr itself      
        if revenue_contributer.present? 
          if revenue_contributer&.chargeable_list.present?
            #divide the cost equally across all chargeables associated with the lr
            revenue_contributer.chargeable_list.each do |rc|
              obj.create_cost_revenue(rc, ((100/revenue_contributer.chargeable_list&.length)*so_percentage), nil, nil, nil, nil, true)
            end  
          else 
            #create the cost revenue relationship with the lr directly in case chargeable_list is empty for the lr
           obj.create_cost_revenue(revenue_contributer, (100*so_percentage), nil, nil, nil, nil, true)
          end
        end
       end
      end
    end
  end

  def manifest_cost_applicable_lrs(manifest, so_facility_id=nil)
    applicable_lrs = []
    applicable_lrs = manifest.sub_manifests.select { |sm| sm.entry_facility_id == so_facility_id || sm.exit_facility_id == so_facility_id }.map(&:lrs).compact.flatten if so_facility_id.present? && manifest.sub_manifests.present?
    applicable_lrs = manifest.lrs unless applicable_lrs.present?
    applicable_lrs
  end

  def get_extended_cost_contributor_map(obj=self)
    _out = ExtensionManager.call_extension(:service_order_cost_contributors, supplementary_service_order&.participants,
                                             supplementary_service_order: supplementary_service_order, service_order_vendor_bill: obj)
    _out = _out.first if _out.is_a?(Array)
    _out.is_a?(Hash) && _out.present? ? _out : {}
  end

  def find_and_validate_cost_contributors(transport_order_ids=[])
    transport_orders = TransportOrder.where(id: transport_order_ids, service_provider_id: self.shipper_id).uncanceled.all # do we need to preload anything?
    raise ShipxException.new("Unable to identify all cost contributors -- [#{transport_order_ids}]", self) unless transport_orders.size == transport_order_ids.compact.size
    error_message = []
    transport_orders.each do |to|
      error_message << "Transport Order# #{to.number} AttachedVehicleOrder Present" if to.attached_vehicle_order_id.present?
      error_message << "Transport Order# #{to.number} is not a valid revenue document" unless to.automatic_charge_computation_required?
    end
    raise ShipxException.new("Invalid cost contributor data -- #{error_message.join(",")}", self) if error_message.present?
    transport_orders
  end

  def create_general_event(attrs,  event_type=Event::GENERAL)
    # Charge calculation was calling this and failing due to only single attirbute compared to transport_order which has two attributes. So, added dummy. Not getting used. :(
    supplementary_service_order.create_event_for_general(attrs[:description], attrs[:occurred_at], attrs[:event_location_facility_id],  attrs[:reported_by])
    supplementary_service_order.save!
  end

  def summary
    supplementary_service_order.summary
  end

  def vehicle_number
    supplementary_service_order&.vehicle_number
  end

  def reconcilable_summary
    summary
  end

  private

  def decimal_value_from_provided_for(method_name, *args)
    service_order_provided_for.respond_to?(method_name) ? 
      service_order_provided_for.send(method_name, *args) : 
      BigDecimal(0)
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
