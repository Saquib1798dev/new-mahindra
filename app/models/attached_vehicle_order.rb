class AttachedVehicleOrder < TransportOrder
  # belongs_to :attached_vehicle
  # belongs_to :invoice
  # has_many :charge_line_items, as: :chargeable, dependent: :destroy
  PAYMENT_MODE    = [Request::TO_BILL, TransportOrder::FOC]

  # list of TransportOrders carried by the attached_vehicle
  # and invoiced through this AttachedVehicleOrder record
  has_many :transport_orders
  include Xmlable

  #validates_presence_of :attached_vehicle_id
  validates :attached_vehicle_id, presence: true, unless: :vehicle_id
  validates :vehicle_id, presence: true, unless: :attached_vehicle_id

  def is_full_load
    true
  end

  def product_category_ids
    @product_category_ids ||= [nil]
  end

  def free_and_used_kms
    if distance.present? && distance_ran.present?
      return [distance, distance_ran]
    elsif base_charge_line_item.present? && base_charge_line_item.notes.present?
      m = base_charge_line_item.notes.match(/Free Kms: (\S+), Used: (\S+)/)
      if m.present?
        return [m[1].to_f, m[2].to_f]
      end
    end
    return [0.0, 0.0]
  end

  def is_billing_montly_free_km_daily?
    contract.try(:billing_cycle_period) != Contract::BILLING_CYCLE_PERIOD_DAILY && contract.try(:free_km_period) == Contract::BILLING_CYCLE_PERIOD_DAILY && contract.try(:attached_vehicle_period).blank?
  end

  def record_run(distance, date=nil)
    return if base_charge_line_item.blank?

    TransportOrder.transaction do
      free_kms, used_kms = free_and_used_kms

      if is_billing_montly_free_km_daily?
        record_run_by_date_wise(distance, date)
        base_charge_line_item.update_attribute(:notes, "Free Kms: #{free_kms}")
      else
        additional_kms_line_item = charge_line_items.find_by_description(TransportOrder::ADDITIONAL_KMS_CHARGE[:description])
        used_kms += distance.to_f
        if additional_kms_line_item.present?
          additional_kms = (date.present? && contract.calendar_id.present? && !contract.calendar.try(:open_on_day?, date.try(:to_time))) ? used_kms : (used_kms >= free_kms ? (used_kms - free_kms).to_i : 0)
          additional_kms_line_item.update_attributes(estimated_units: additional_kms, units: additional_kms, notes: nil)
        end
        base_charge_line_item.update_attribute(:notes, "Free Kms: #{free_kms}, Used: #{used_kms}")
        self.update_attributes(distance_ran: used_kms)
      end
      generate_sequence_number(self.charge_line_items)
      recompute_totals!
    end
  end

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("weight_in_#{uom}") {
      BigDecimal(0)
    }

    define_method("volumetric_weight_in_#{uom}") { |in_wt_per_cft = nil|
      BigDecimal(0)
    }

    define_method("chargable_weight_in_#{uom}") { |in_wt_per_cft = nil|
      BigDecimal(0)
    }
  end

  Request::ROAD_VOLUME_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("volume_in_#{uom}") {
        BigDecimal(0)
    }
  end

  def eway_bill
  end

  def record_additional_hours(duration, date=nil)
    additional_hours_line_items = self.charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_HOURS_CHARGE[:description]}
    return if additional_hours_line_items.blank?

    TransportOrder.transaction do
      if contract.daily_attached_vehicle?
        _hours = duration.to_f + self.extra_hours
        extra_hours = (_hours.to_f > contract.try(:free_hours_per_day).to_f) ? (_hours.to_f - contract.try(:free_hours_per_day).to_f).ceil : 0
        additional_hours_line_items = additional_hours_line_items.select{|ak| !ak.destroyed? && ak.rating_rule.present? && ak.rating_rule.addnl_hours_constraint_met?(extra_hours)}.sort_by{|cl| cl.rating_rule.present? && cl.rating_rule.range_uom.present? ? cl.rating_rule.higher_unit_limit_or_a_big_value : 9999999999 }
        additional_hours_line_items.first.update_attributes(estimated_units: extra_hours, units: extra_hours, notes: "Free: #{contract.try(:free_hours_per_day).to_i}Hrs, Used: #{_hours.ceil}Hrs")
      else
        additional_hours_line_item = find_or_build_additional_hours_line_item_for(date)
        _hours = ((additional_hours_line_item.try(:notes).to_s.match(/Used: (\S+)/).try(:[], 1).presence || fetch_distance_record.sum{|ch| ch.try(:attached_vehicle_order_date).try(:to_date) == date.try(:to_date) ? corrected_distance(ch).to_f : 0}).to_f + duration.to_f)
        extra_hours = (_hours.to_f > contract.try(:free_hours_per_day).to_f) ? (_hours.to_f - contract.try(:free_hours_per_day).to_f).ceil : 0
        _additional_hours_line_item = find_or_build_additional_hours_line_item_for(date, extra_hours)
        (_additional_hours_line_item.presence || additional_hours_line_item).update_attributes(estimated_units: extra_hours, units: extra_hours, notes: "Free: #{contract.try(:free_hours_per_day).to_i}Hrs, Used: #{_hours.ceil}Hrs (#{Lr.formatted_date2(date)})")
      end

      generate_sequence_number(self.charge_line_items)
      recompute_totals!
    end
  end

  def fetch_distance_record
    return [] if transport_orders.blank?
    if transport_orders.first.is_a?(Challan)
      _tos = transport_orders
    elsif transport_orders.first.is_a?(Lr) || transport_orders.first.is_a?(TripOrder)
      # avs = AttachedVehicleOrder.where(id: transport_orders.map{|_to| _to.is_a?(TripOrder) ? _to.manifest.try(:challan) : _to.is_a?(Lr) ? _to.procurement_challans : _to.challan}.flatten.compact.map(&:attached_vehicle_order_id).uniq.compact)
      avs = AttachedVehicleOrder.where(id: transport_orders.flat_map{|to| to.is_a?(TripOrder) ? [to.manifest&.challan] : to.is_a?(Lr) ? to.procurement_challans : to.is_a?(Challan) ? [to] : [to&.challan] }.compact.map(&:attached_vehicle_order_id).uniq)
      _tos = avs.map(&:transport_orders).to_a.flatten.uniq
    else
      _tos = []
    end
  end

  def recompute_distance!(auto_save=true)
    TransportOrder.transaction do
      invalid_line_items = []
      records = fetch_distance_record.sort_by{|ch| ch.try(:attached_vehicle_order_date)}.group_by{|ch| ch.try(:attached_vehicle_order_date).try(:to_date)}
        
      if is_billing_montly_free_km_daily?
        records.each do |date, challans|
          record_run_by_date_wise(nil, date, challans.sum{|_to| corrected_distance(_to).to_f})
        end
        invalid_additional_kms_line_items = charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_KMS_CHARGE[:description] && !records.map{|k,v| Lr.formatted_date2(k)}.include?(cl.notes.to_s.match(/(\((.*)\))/).try(:[], 2))}.select{|cl| !cl.destroyed? }
        invalid_line_items += invalid_additional_kms_line_items.map(&:destroy) if invalid_additional_kms_line_items.size > 1
      else
        additional_kms_line_items = self.charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_KMS_CHARGE[:description]}
        free_kms, used_kms, additional_kms = self.distance, 0, 0
        records.each do |date, challans|
          _distance = challans.sum{|_to| corrected_distance(_to).to_f}
          if contract&.calendar_id.present? && !contract&.calendar.try(:open_on_day?, date.try(:to_time))
            additional_kms += _distance.to_f
          else
            used_kms += _distance.to_f
          end
        end
        additional_kms += (used_kms >= free_kms ? (used_kms - free_kms).to_i : 0).to_i
        if additional_kms_line_items.present?
          additional_kms_line_item = additional_kms_line_items.select{|ak| ak.rating_rule.present? && ak.rating_rule.addnl_km_constraint_met?(additional_kms)}.sort_by{|cl| cl.rating_rule.present? && cl.rating_rule.range_uom.present? ? cl.rating_rule.higher_unit_limit_or_a_big_value : 9999999999}.try(:first)
          additional_kms_line_item.update_attributes(estimated_units: additional_kms, units: additional_kms, notes: nil) if additional_kms_line_item.present?
          invalid_line_items += additional_kms_line_items.select{|cl| cl.id != additional_kms_line_item.try(:id)}.map(&:destroy) if additional_kms_line_items.size >1
        end
        base_charge_line_item = charge_line_items.detect{|cl| cl.description == RatingRule::FREIGHT_CHARGE}
        base_charge_line_item.update_attributes(notes: "Free Kms: #{free_kms}, Used: #{used_kms}") if base_charge_line_item.present?
        self.update_attributes(distance_ran: used_kms)
      end
      if(auto_save)
        generate_sequence_number(self.charge_line_items - invalid_line_items)
        recompute_totals!
      end
    end
  end

  def recompute_hours!(auto_save=true)
    additional_hours_line_items = self.charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_HOURS_CHARGE[:description]}
    return if additional_hours_line_items.blank?

    TransportOrder.transaction do
      invalid_line_items = []

      if contract.daily_attached_vehicle?
        _hours = fetch_distance_record.sum{|ch| corrected_hours(ch).to_f}
        extra_hours = (_hours.to_f > contract.try(:free_hours_per_day).to_f) ? (_hours.to_f - contract.try(:free_hours_per_day).to_f).ceil : 0
        additional_hours_line_item = additional_hours_line_items.select{|ak| ak.rating_rule.present? && ak.rating_rule.addnl_hours_constraint_met?(extra_hours)}.sort_by{|cl| cl.rating_rule.present? && cl.rating_rule.range_uom.present? ? cl.rating_rule.higher_unit_limit_or_a_big_value : 9999999999 }.try(:first)
        additional_hours_line_item.update_attributes(estimated_units: extra_hours, units: extra_hours, notes: "Free: #{contract.try(:free_hours_per_day).to_i}Hrs, Used: #{_hours.ceil}Hrs") if additional_hours_line_item.present?
        invalid_line_items += additional_hours_line_items.select{|cl| cl.id != additional_hours_line_item.try(:id)}.map(&:destroy) if additional_hours_line_items.size >1
        self.update_attributes(extra_hours: extra_hours)
      else
        records = fetch_distance_record.sort_by{|ch| ch.try(:attached_vehicle_order_date)}.group_by{|ch| ch.try(:attached_vehicle_order_date).try(:to_date)}
        total_extra_hours = 0
        records.each do |date, challans|
          _hours = challans.sum{|_to| corrected_hours(_to).to_f}
          extra_hours = (_hours.to_f > contract.try(:free_hours_per_day).to_f) ? (_hours.to_f - contract.try(:free_hours_per_day).to_f).ceil : 0
          additional_hours_line_item = find_or_build_additional_hours_line_item_for(date, extra_hours)
          additional_hours_line_item.update_attributes(estimated_units: extra_hours, units: extra_hours, notes: "Free: #{contract.try(:free_hours_per_day).to_i}Hrs, Used: #{_hours.ceil} (#{Lr.formatted_date2(date)})") if additional_hours_line_item.present?
          total_extra_hours += extra_hours
        end
        invalid_additional_hours_line_items = charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_HOURS_CHARGE[:description] && !records.map{|k,v| Lr.formatted_date2(k)}.include?(cl.notes.to_s.match(/(\((.*)\))/).try(:[], 2))}.select{|cl| !cl.destroyed? }
        invalid_line_items += invalid_additional_hours_line_items.map(&:destroy) if invalid_additional_hours_line_items.size > 1
        invalid_additional_kms_line_items = charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_KMS_CHARGE[:description] && !records.map{|k,v| Lr.formatted_date2(k)}.include?(cl.notes.to_s.match(/(\((.*)\))/).try(:[], 2))}.select{|cl| !cl.destroyed? }
        invalid_line_items += invalid_additional_kms_line_items.map(&:destroy) if invalid_additional_kms_line_items.size > 1
        self.update_attributes(extra_hours: total_extra_hours)
      end

      if(auto_save)
        generate_sequence_number(self.charge_line_items - invalid_line_items)
        recompute_totals!
      end
    end
  end

  def return_or_build_charge_line_items
    if charge_line_items.blank?
      self.compute_rate_and_save
      self.reload
    end
    get_charge_line_items
  end

  def compute_rate_and_save
    TransportOrder.transaction do
      if attached_vehicle_id.present?
        contract = attached_vehicle.contract
      else
        contract = contract.presence || service_provider.valid_adhoc_attached_vehicle_contract(transport_orders.first)
      end

      return unless contract.present?
      self.contract_id = contract.id
      self.total_charge = 0.0
      base_line_item = nil
      line_items_list = []
      return [] unless contract.present?
      _contract = contract.inherited_from_contract.presence || contract
      base_rule = _contract.rating_rules.where(charge_type: RatingRule::FREIGHT_CHARGE).valid_for_date(transaction_date.try(:to_date).presence || Date.today).find { |rule| rule.serviced_truck_category.truck_category_id == truck_category_id }
      return unless base_rule.present?

      base_line_item = self.charge_line_items.find_by_description(base_rule.charge_type)
      if base_line_item.blank?
        opts = {
          description: base_rule.charge_type,
          unit_measure: RatingRule::ABSOLUTE,
          fixed: false,
          units: 1,
          estimated_units: 1,
          rating_rule_id: base_rule.id,
          is_minimum_charge: true,
          read_only: false
        } # unit_charge, total_charge, notes -- filled while pro-rating
        base_line_item = self.charge_line_items.build(opts)
      end
      line_items_list << base_line_item
      additional_rules = additional_charge_type_rules
      additional_rules.each do |rule|
        line_item = self.charge_line_items.find_by_description(rule.charge_type)
        ex_rule = RatingRule.find_by_id(line_item.try(:rating_rule_id))
        if line_item.blank? || ex_rule.blank?
          unit = rule.unit.presence || RatingRule::ABSOLUTE
          units = unit == RatingRule::ABSOLUTE ? 1 : 0
          total_charge = units * rule.fixed_charges_per_unit.to_f
          total_charge = -1 * total_charge if ChargeHelperMethods.is_penalty?(rule.charge_type)
          opts = {
            description: rule.charge_type,
            unit_measure: unit,
            fixed: false,
            unit_charge: rule.fixed_charges_per_unit,
            units: units,
            estimated_units: units,
            total_charge: total_charge.round(2),
            rating_rule_id: rule.id,
            is_minimum_charge: false,
            read_only: false
          }
          line_item = self.charge_line_items.build(opts)
        end
        line_items_list << line_item
      end

      if attached_vehicle_id.present? && !contract.daily_attached_vehicle?
        billing_cycle_start, billing_cycle_end =
          contract.invoice_duration_dates_per_billing_cycle(vehicle_arrived_at.to_date)
        factor = if vehicle_arrived_at == attached_vehicle.starts_at &&
                     vehicle_arrived_at > billing_cycle_start.midnight &&
                     attached_vehicle.ends_at.end_of_day < billing_cycle_end.midnight
                   # Pro-rate the only avo which is smaller than a billing cycle
                   (attached_vehicle.ends_at.end_of_day - attached_vehicle.starts_at.midnight) / (billing_cycle_end.end_of_day - billing_cycle_start.midnight)
                 elsif vehicle_arrived_at == attached_vehicle.starts_at &&
                     vehicle_arrived_at > billing_cycle_start.midnight
                   # Pro-rate the first avo which starts later than billing cycle's start
                   (billing_cycle_end.end_of_day - vehicle_arrived_at.midnight) / (billing_cycle_end.end_of_day - billing_cycle_start.midnight)
                 elsif vehicle_arrived_at < attached_vehicle.ends_at.end_of_day &&
                     attached_vehicle.ends_at.end_of_day < billing_cycle_end.midnight
                   # Pro-rate the last avo which ends before billing cycle's end
                   (attached_vehicle.ends_at.end_of_day - billing_cycle_start.midnight) / (billing_cycle_end.end_of_day - billing_cycle_start.midnight)
                 else
                   1
                 end
      else
        factor = 1 # For Adhoc Attached vehicle Order rate
      end
      base_line_item.total_charge = base_line_item.unit_charge = ((base_line_item.rating_rule&.min_charges&.to_f * factor) rescue 0.0).round(2)
      base_line_item.save!
      self.distance, self.distance_ran = ((base_line_item.rating_rule&.higher_unit_limit&.to_f * factor)  rescue 0.0), 0.0
      recompute_distance!(false)
      additional_km_charge_line_items = self.charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_KMS_CHARGE[:description]}
      if additional_km_charge_line_items.size > 1
        additional_km_charge_line_items.each{ |cl| line_items_list << cl }
        line_items_list.delete_if{|cl| cl.description == TransportOrder::ADDITIONAL_KMS_CHARGE[:description] && cl.new_record?}
      end
      recompute_hours!(false)
      additional_hrs_charge_line_items = self.charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_HOURS_CHARGE[:description]}.select { |cl| !cl.destroyed? }
      if additional_hrs_charge_line_items.size > 1
        additional_hrs_charge_line_items.each{ |cl| line_items_list << cl }
        line_items_list.delete_if{|cl| cl.description == TransportOrder::ADDITIONAL_HOURS_CHARGE[:description] && cl.new_record?}
      end
      self.charge_line_items.select(&:is_tax_line?).map(&:destroy)
      build_tax_charge_line_item(line_items_list).each { |tax_line|
        line_items_list.push(tax_line)
      }
      line_items_list.each { |line_item| self.total_charge += line_item.total_charge.to_f }
      generate_sequence_number(line_items_list)
      save!
      recompute_totals! #Force recompute total charge mismatch so added this line 
      generate_invoice_offline(vehicle_arrived_at.to_date)
    end
  end

  def additional_charge_type_rules
    return [] unless contract.present?

    additional_charge_types = RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_AVO)
    additional_rules = contract.rating_rules.where(charge_type: additional_charge_types).all

    # check for rules in inherited-from-contract for charge-types that are not in self.contract
    additional_charge_types -= additional_rules.map(&:charge_type).uniq
    if contract.additional_charge_inherited_from_contract.present? && additional_charge_types.present?
      additional_rules += contract.additional_charge_inherited_from_contract.rating_rules.where(charge_type: additional_charge_types).all
    end

    additional_rules = additional_rules.select { |r| r.matches_truck_category?(truck_category_id) }.group_by(&:charge_type)
    additional_rules = additional_rules.map do |charge_type, rules|
                        if charge_type.in?([ADDITIONAL_KMS_CHARGE[:description], ADDITIONAL_HOURS_CHARGE[:description]])
                          rules
                        else
                          rules.detect { |r| r.serviced_truck_category.present? } || rules.first
                        end
                       end.compact.flatten.uniq
  end

  def recompute_totals!
    charge_line_items.where(description: RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_AVO)).each { |line_item|
      total_charge = line_item.units.to_f * line_item.unit_charge.to_f
      total_charge = -1 * total_charge if ChargeHelperMethods.is_penalty?(line_item.description)
      line_item.total_charge = total_charge.round(2)
      line_item.save!
    }
    reload
    recompute_tax!(charge_line_items)
    reload
    set_total_charge(charge_line_items)
    save!
  end

  def transaction_date
    vehicle_arrived_at.presence || created_at || Time.current
  end

  def invoice_trigger_state
    # it is always ready to be invoiced
    Contract::WHEN_TO_INVOICE_OPTIONS.last
  end

  def actual_chargeable_weight_in_tonnes
    0.0
  end

  def actual_chargeable_weight_in_kgs
    0.0
  end

  def actual_chargeable_weight_in_lbs
    0.0
  end

  def actual_chargeable_weight_in_measure
    0.0
  end

  def delivery_ba_name
    self.service_provider_name
  end

  def get_invoice_customer_vendor_facility_ids
    return transport_orders.first.try(:get_invoice_customer_vendor_facility_ids).to_a if attached_vehicle_id.blank? 
    [attached_vehicle.try(:service_provider).try(:primary_facility_id), attached_vehicle.try(:facility_id)]
  end


  def assign_service_lane
    # nothing to do
  end

  def transport_order_reference
    display_name
  end

  def validity_range
    bill_range_start, bill_range_end = (attached_vehicle.send(:billing_cycle_dates, vehicle_arrived_at) rescue [Time.zone.now, Time.zone.now])
    [vehicle_arrived_at.midnight,
     [attached_vehicle.try(:ends_at).try(:end_of_day), bill_range_end.try(:end_of_day)].compact.min]
  end

  def summary
    #return "" if attached_vehicle.blank?
    [display_name,
     truck_category_name,
     validity_range.map { |t| TranstechHelper.notify_date_without_time(t) }.join(' to ')].join("/ ")
  end

  def reconcilable_summary
     summary
  end

  def summary_with_delivery
    #return "" if attached_vehicle.blank?
    [vehicle.try(:owners_name).presence || service_provider_name,
     "under contract #{contract.try(:name)}",
     truck_category_name,
     validity_range.map { |t| TranstechHelper.notify_date_without_time(t) }.join(' to ')].join("/ ")
  end

  def base_charge_line_item
    @base_charge_line_item ||= charge_line_items.find_by_description(RatingRule::FREIGHT_CHARGE)
  end

  def date_within_invoice_range?(date)
    return false unless date.present? && invoice.present?
    invoice_start_time.present? && invoice_end_time.present? && 
      date >= invoice_start_time && date <= invoice_end_time
  end

  def invoice_start_time
    invoice.try(:billing_dates).try(:first).try(:midnight)
  end

  def invoice_end_time
    invoice.try(:billing_dates).try(:last).try(:end_of_day)
  end

  def filtered_transport_orders
    list_lrs = []
    trip_order = transport_orders.select{|to| to.is_a?(TripOrder) }
    if trip_order.present?
      trip_order_lr_id = trip_order.map{|tro| tro.lrs.map(&:id) }.flatten.uniq
      list_lrs = transport_orders.reject { |r| trip_order_lr_id.include?(r.id) }
    else
      list_lrs = transport_orders
    end
    if trip_level_charges_required?
      list_lrs += revenue_contributers.map{|r| r.revenue_contributer }
    end
    list_lrs.to_a.flatten.uniq
  end

  def all_tos_part_of_avo
    tos = []
    secondary_lr_challans = filtered_transport_orders.select{|to| to.is_a?(Challan) || to.is_secondary}
    if secondary_lr_challans.present?
      tos = secondary_lr_challans.map{|to| to.requestable_for_billing }.flatten.uniq
    else
      tos = filtered_transport_orders + filtered_transport_orders.map{|to| to&.lrs if to.respond_to?(:lrs) }.flatten.uniq
    end
    tos.flatten.compact.uniq
  end

  def vehicle_number
    attached_vehicle.try(:display_name).presence || vehicle.try(:registration_number)
  end

  def truck_category_name
    truck_category.try(:name).presence || attached_vehicle.try(:truck_category_name)
  end

  def trip_level_charges_required?
    contract.try(&:trip_level_charge_required?).present?
  end

  def charges_only_at_vehicle_order?
     !trip_level_charges_required?
  end

  def percentage_for_challan(challan_lists)
    (1.0/ challan_lists).to_f.round(3)
  end

  def self.create_or_destroy_cost_revenue(avo=nil)
    avos = avo.present? ? [avo] : AttachedVehicleOrder.where(state: [CREATED, DISPATCHED, DELIVERED]).where("delivered_at BETWEEN ? AND ?", Date.yesterday.beginning_of_day, Date.yesterday.end_of_day)
    avos.each do |avo|
      puts "Mark Attached Vehicle Order ID #{avo.id} as completed"
      avo.revenue_contributers.map(&:destroy)
      challans = avo.fetch_challans(avo.vehicle_arrived_at)
      if challans.present?
        percentage_challans = avo.percentage_for_challan(challans.length)
        challans.each do |challan|
          if SidekiqWorker.is_worker_active?(MarkAvoAsCompletedWorker)
            Rails.logger.info("AttachedVehicleOrder---self.create_or_destroy_cost_revenue---MarkAvoAsCompletedWorker---")
            MarkAvoAsCompletedWorker.perform_async(challan.id, avo.id, percentage_challans)
          else
            Rails.logger.info("AttachedVehicleOrder---self.create_or_destroy_cost_revenue---DelayedJob---")
            challan.send_later(:mark_avo_as_completed, avo, percentage_challans)
          end
        end
      end
    end
  end

  def fetch_challans(date=Time.now)
    challans = nil
    if trip_level_charges_required?
      cycle_start_date, cycle_end_date = billing_cycle_dates(date)
      challans = Challan.where("state NOT IN ('#{TransportOrder::CANCELED}') and date(dispatch_date) >= ? and date(dispatch_date) <= ? and attached_vehicle_id = ? and attached_vehicle_order_id is null", cycle_start_date.midnight.to_date, cycle_end_date, attached_vehicle_id)
    else
      challans = Challan.where("state NOT IN ('#{TransportOrder::CANCELED}') and attached_vehicle_order_id = ?",self.id)
    end
    challans
  end

  def lr_count
    0 # stub
  end

  def additional_stops
    0
  end

  def number_of_packages
    transport_orders.map{|to| (to.is_a?(TripOrder) && !contract.try(:is_adhoc?)) ? 0 : to.number_of_packages.to_f }.sum
  end

  def tax_line_item_required?
     return false if invoice.try(:tax_exempt?)
     invoice_provided_service = invoice.try(:invoice_provided_service_option).try(:provided_service)
     invoice_provided_service.present? ?  invoice_provided_service.service_tax_exempt? ? false : true  : contract.present? ? contract.is_taxable? : !provided_service.service_tax_exempt?
  end

  def payment_entity_detail
    "Attached Vehicle Order: #{transport_order_reference}"
  end
  
  def display_name
    attached_vehicle.try(:display_name).presence || vehicle.try(:registration_number)
  end

  def provision_details_reversal_for_child
    _transport_orders = self.transport_orders.select{|lr| lr.active_revenue_provision_detail.present? }
    return if _transport_orders.blank?
    _transport_orders.map(&:close_provision)
  end

  protected

  def billing_cycle_dates(date)
    unless contract.billing_cycle_period.eql?(Contract::BILLING_CYCLE_PERIOD_NEVER)
      contract.invoice_duration_dates_per_billing_cycle(date.to_date)
    else
      [date.beginning_of_month, date.end_of_month]
    end
  end

  def corrected_distance(obj)
    return obj.try(:actual_distance) if contract.try(:contract_distances_hash).blank?
    _dist = nil
    contract.contract_distances_hash.each do |k,v|
      case k
        when ContractDistance::CONTRACT_ACTUAL_DISTANCE        then _dist = obj.distance_ran
        when ContractDistance::CONTRACT_FACILITY_PAIR_DISTANCE then _dist = obj.facility_pair_distance
        when ContractDistance::CONTRACT_LATLNG_DISTANCE        then _dist = obj.geoarc_distance
        when ContractDistance::CONTRACT_GOOGLE_DISTANCE        then _dist = obj.google_api_distance 
      end
      _dist = charge_line_items.detect{|cl| cl.description == RatingRule::FREIGHT_CHARGE}.try(:rating_rule).try(:distance_plus_percentage, _dist.to_f, v.to_f) if _dist.present? 
      return _dist if _dist.present?
    end
    _dist
  end

  def corrected_hours(obj)
    return 0.0 unless obj.is_a?(TransportOrder)
    return obj.extra_hours if obj.extra_hours.to_f > 0
    if contract.free_hours_per_day.to_f > 0
      obj.transport_order_extension.try(:total_hours_ran).to_f
    elsif contract.calendar.present?
      obj.transport_order_extension.try(:over_time_in_hours).to_f
    else
      0.0
    end        
  end

  def record_run_by_date_wise(distance, date, used_kms=nil)
    additional_kms_line_item = find_or_build_additional_kms_line_item_for(date)
    return if additional_kms_line_item.blank?
    free_kms = free_and_used_kms.first
    used_kms = used_kms.presence || ((additional_kms_line_item.try(:notes).to_s.match(/Used: (\S+)/).try(:[], 1).presence || fetch_distance_record.sum{|ch| ch.try(:attached_vehicle_order_date).try(:to_date) == date.try(:to_date) ? corrected_distance(ch).to_f : 0}).to_f + distance.to_f)
    additional_kms = (contract.calendar_id.present? && !contract.calendar.try(:open_on_day?, date.try(:to_time))) ? used_kms : (used_kms >= free_kms ? (used_kms - free_kms).to_i : 0)
    _additional_kms_line_item = find_or_build_additional_kms_line_item_for(date, additional_kms)
    (_additional_kms_line_item.presence || additional_kms_line_item).update_attributes(estimated_units: additional_kms, units: additional_kms, notes: "Used: #{used_kms.to_i} (#{Lr.formatted_date2(date)})")
    self.update_attributes(distance_ran: used_kms)
  end

  def find_or_build_additional_kms_line_item_for(date, addln_kms=nil)
    additional_kms_line_items = charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_KMS_CHARGE[:description]}
    if addln_kms.present?
      additional_kms_line_items = additional_kms_line_items.select{|ak| !ak.destroyed? && ak.rating_rule.present? && ak.rating_rule.addnl_km_constraint_met?(addln_kms)}.sort_by{|cl| cl.rating_rule.present? && cl.rating_rule.range_uom.present? ? cl.rating_rule.higher_unit_limit_or_a_big_value : 9999999999 }
      additional_kms_line_items = additional_kms_line_items.select{|cl| cl.rating_rule.serviced_truck_category.present?}.presence || additional_kms_line_items
    end
    return nil if additional_kms_line_items.blank?
    additional_kms_line_item = additional_kms_line_items.detect{|cl| cl.notes.to_s.match(/(\((.*)\))/).try(:[], 2) == Lr.formatted_date2(date)}
    return additional_kms_line_item if additional_kms_line_item.present?
    return additional_kms_line_items.first if additional_kms_line_items.size == 1 && additional_kms_line_items.first.new_record?
    self.charge_line_items.build(additional_kms_line_items.first.attributes.reject{|k,v| ["id", "creator_id", "updater_id", "created_at", "updated_at", "notes"].include?(k)})
  end

  def find_or_build_additional_hours_line_item_for(date, extra_hours=nil)
    additional_hours_line_items = charge_line_items.select{|cl| cl.description == TransportOrder::ADDITIONAL_HOURS_CHARGE[:description]}
    if extra_hours.present?
      additional_hours_line_items = additional_hours_line_items.select{|ak| !ak.destroyed? && ak.rating_rule.present? && ak.rating_rule.addnl_hours_constraint_met?(extra_hours)}.sort_by{|cl| cl.rating_rule.present? && cl.rating_rule.range_uom.present? ? cl.rating_rule.higher_unit_limit_or_a_big_value : 9999999999 }
      additional_hours_line_items = additional_hours_line_items.select{|cl| cl.rating_rule.serviced_truck_category.present?}.presence || additional_hours_line_items
    end
    return nil if additional_hours_line_items.blank?
    additional_hours_line_item = additional_hours_line_items.detect{|cl| cl.notes.to_s.match(/(\((.*)\))/).try(:[], 2) == Lr.formatted_date2(date) || cl.notes.blank?}
    return additional_hours_line_item if additional_hours_line_item.present?
    return additional_hours_line_items.first if additional_hours_line_items.size == 1 && additional_hours_line_items.first.new_record?
    self.charge_line_items.build(additional_hours_line_items.first.attributes.reject{|k,v| ["id", "creator_id", "updater_id", "created_at", "updated_at", "notes"].include?(k)})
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
