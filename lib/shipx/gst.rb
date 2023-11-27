module Gst
	class << self

		def is_gst?(service, date)
			return false if service.blank?
			service.service_gst?(date)
		end

		def cgst(service, date)
			return 0.0 if service.blank?
			service.active_tax_rate_hash(date)[:cgst_rate].to_f
		end

		def sgst(service, date)
			return 0.0 if service.blank?
			service.active_tax_rate_hash(date)[:sgst_rate].to_f
		end

		def igst(service, date)
			return 0.0 if service.blank?
			service.active_tax_rate_hash(date)[:igst_rate].to_f
		end

    def utgst(service, date)
      sgst(service, date)
    end

    def same_state?(invoice_or_contract)
      return if invoice_or_contract.blank?
      from_state_code(invoice_or_contract) == to_state_code(invoice_or_contract)
    end

    def is_utgst_applicable?(inv_or_ct, service = nil)
      is_cgst_applicable?(inv_or_ct, service) && State.find_by_name(from_state(inv_or_ct)).try(:is_union_territory?)
    end

    def is_sgst_applicable?(inv_or_ct, service = nil)
      is_cgst_applicable?(inv_or_ct, service) && !is_utgst_applicable?(inv_or_ct, service)
    end

    def is_cgst_applicable?(inv_or_ct, service=nil)
      !is_igst_applicable?(inv_or_ct, service)
    end

    def is_igst_applicable?(inv_or_ct, service = nil)
      return true  if bill_to_sez?(inv_or_ct)
      return false if service.present? && (!service.igst_applicable? || igst_not_needed_for_gta?(inv_or_ct, service))
      !same_state?(inv_or_ct)
    end

    def igst_not_needed_for_gta?(inv_or_ct, service)
      return false if inv_or_ct.blank? || service.blank?
      service.is_gta? && inv_or_ct.customer_gst_number.blank? && (inv_or_ct.customer&.legal_entity_type.blank? || !Invoice.gta_special_legal_classes.include?(inv_or_ct&.customer&.legal_entity_type.upcase))
    end

    def from_state_code(inv_or_ct)
      return if inv_or_ct.blank?
      State.code_for(from_state(inv_or_ct))
    end

    def to_state_code(inv_or_ct)
      return if inv_or_ct.blank?
      State.code_for(to_state(inv_or_ct))
    end

    def from_state(inv_or_ct)
      return if inv_or_ct.blank?
      _state = nil
      if inv_or_ct.is_a?(Invoice)
        _state = inv_or_ct.invoice_state if inv_or_ct.vendor_id != inv_or_ct.shipx_customer_id
        _state = _state.presence || inv_or_ct.vendor_facility.try(:state).presence || inv_or_ct.vendor_address.try(:state).presence
      else
        _state = inv_or_ct.invoice_from.try(:state)
      end
      _state
    end

    def to_state(inv_or_ct)
      return if inv_or_ct.blank?
      _state = nil
      if inv_or_ct.is_a?(Invoice)
        _state = inv_or_ct.invoice_state if inv_or_ct.shipper_id != inv_or_ct.shipx_customer_id
        _state = _state.presence || inv_or_ct.customer_facility.try(:state).presence || inv_or_ct.customer_address.try(:state).presence
      else
        _state = inv_or_ct.invoice_to.try(:state)
      end
      _state
    end

		def gst_reverse_charge?(provided_service, date)
			Gst.is_gst?(provided_service.try(:service), date) && provided_service.try(:service_tax_exempt?)
		end

    def tax_based_on(type, rec, service = nil)
      if type == RatingRule::IGST_TAX
        is_igst_applicable?(rec, service)
      elsif type == RatingRule::CGST_TAX
        is_cgst_applicable?(rec, service)
      elsif type == RatingRule::SGST_TAX
        is_sgst_applicable?(rec, service)
      elsif type == RatingRule::UTGST_TAX
        is_utgst_applicable?(rec, service)
      end
    end

    def bill_to_sez?(inv_or_ct)
      if inv_or_ct.is_a?(Invoice)
        inv_or_ct.bill_to_sez?
      else
        inv_or_ct&.invoice_to&.is_sez?
      end
    end
  end
end
