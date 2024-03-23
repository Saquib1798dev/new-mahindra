class FordRatingLogic
  FORD_MILKRUN_1WAY    = "FORD-MILKRUN-1WAY"
  FORD_MILKRUN_2WAY    = "FORD-MILKRUN-2WAY"
  FORD_LONGHAUL_1WAY   = "FORD-LONGHAUL-1WAY"
  FORD_LONGHAUL_2WAY   = "FORD-LONGHAUL-2WAY"

  def update_challan_origin(event)
    return unless [Event::DISPATCHED, Event::CREATED].include?(event.event_type)
    return unless obj.present? && obj.is_a?(Challan) && obj.requestable.is_a?(Manifest)
    obj = event.try(:eventable)
    remap_orig_dest(obj)
  end

  def freight_for(lr)
    orig_contract, orig_rating_rule = lr.contract_id, lr.rating_rule_id
    freight = lr.rate.try(:[], 0).to_f
    lr.contract_id, lr.rating_rule_id = orig_contract, orig_rating_rule
    freight
  end

  def remap_orig_dest(obj)
    Challan.transaction do
      return unless obj.edit_charge?

      trip = obj.requestable
      return unless [FORD_MILKRUN_1WAY, FORD_MILKRUN_2WAY].include?(trip.procurement_type)
      return unless trip.present? && trip.shipper_id == FordShipxIntegrator.ford_company.id && trip.reference_number.present? && trip.manifest_stops.present?

      lr_freight_hash = {}

      trip.lrs.each do |lr|
        if lr_freight_hash[lr.consignor_address_id].to_f == 0
          lr_freight_hash[lr.consignee_address_id] = lr.contract_id.present? ? lr.freight_charge.to_f : lr.rate[0].to_f
        end
      end

      if lr_freight_hash.select{|k,v| v.to_f == 0 }.present?
        farthest_lr_origin_id = trip.farthest_facility(trip.final_destination_facility, trip.manifest_stops.map(&:facility)).try(:id)
      else
        farthest_lr_origin_id = lr_freight_hash.key(lr_freight_hash.values.max)
      end

      farthest_facility = Facility.find_by_id(farthest_lr_origin_id) if farthest_lr_origin_id.present?
      if farthest_facility.present?
        obj.assign_attributes(consignor_address_id: farthest_facility.id,
                              consignor_city: farthest_facility.city,
                              consignor_state: farthest_facility.state,
                              consignor_pin: farthest_facility.pin)
        if obj.changed?
          obj.save!
          obj.compute_rate_offline if obj.automatic_charge_computation_required?
        end
        _to = trip.trip_order
        if _to.present?
          _to.assign_attributes(consignor_address_id: farthest_facility.id,
                                consignor_city: farthest_facility.city,
                                consignor_state: farthest_facility.state,
                                consignor_pin: farthest_facility.pin)
          if _to.changed?
            _to.save!
            _to.compute_rate_offline if _to.automatic_charge_computation_required?
          end
        end
      end
    end
  end

  def filter_contracts(params)
    contracts, chargable = params[:contracts], params[:chargable]

    trip = if chargable.is_a?(Lr)
             chargable.active_manifest
           elsif chargable.is_a?(TripOrder)
             chargable.manifest
           elsif chargable.is_a?(Challan)
             chargable.requestable
           else
             nil
           end

    return contracts unless trip.is_a?(Manifest)
    return contracts unless trip.shipper_id == FordShipxIntegrator.ford_company.id && trip.reference_number.present? #&& trip.manifest_stops.present?
    return contracts unless [FORD_MILKRUN_1WAY, FORD_MILKRUN_2WAY, FORD_LONGHAUL_1WAY, FORD_LONGHAUL_2WAY].include?(trip.procurement_type)

    trip_type = trip.procurement_type == FORD_MILKRUN_1WAY || trip.procurement_type == FORD_LONGHAUL_1WAY ? "1WAY" : "2WAY"
    contracts.select { |ct| ct.name.match(/^#{trip_type}/i)}.presence || contracts
  end
end

