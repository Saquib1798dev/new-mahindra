# == Schema Information
#
# Table name: reconciliations
#
#  id                :integer          not null, primary key
#  file_upload_id    :integer
#  customer_id       :integer
#  vendor_id         :integer
#  status            :string(15)
#  invoice_type      :string(15)
#  reference_number  :string(50)
#  date_type         :string(50)
#  start_date        :datetime
#  end_date          :datetime
#  uploaded_row_size :integer
#  creator_id        :integer
#  updater_id        :integer
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  notes             :string(255)
#  reason            :string(255)
#

module ReconciliationsHelper

	def display_company_name_for(reconcile)
		return nil if reconcile.blank?
		reconcile.customer_id == current_company.id ? reconcile.vendor_name : reconcile.customer_name
	end

	def transport_order_number_with_link(document)
    if document.is_a?(TripOrder)
        link_to_if document.manifest.try(:number).present?, document.manifest.try(:number), :controller => 'manifests', :action => 'show', :id => document.manifest.try(:id) 
    elsif document.is_a?(SuppServiceOrderBill)
      link_to document.supplementary_service_order.number, service_order_path(document.supplementary_service_order)
    else
      path = document.is_a?(Lr) ? consignment_path(document) : procurement_challan_path(document.response, document)
      link_to document.number, path
    end
  end

	def compare_two_data(from_system=nil, import=nil)
		return nil if import.blank? 
		return nil if !import.is_a?(String) && (import.zero? && from_system.zero?)
		from_system == import ?  image_tag('tick.png') :  image_tag('cross_old.png')
	end

	def charge_list_for(chargeable, rec_det)
		return [] if chargeable.blank?
		cl_des = chargeable.charge_line_items.sort_by(&:sequence_number).map(&:description).presence || []
		rec_ch_dec = rec_det.charges_hash.keys.presence || []
		(cl_des + rec_ch_dec).compact.uniq
	end

	def display_charge_name_by(description)
		return "" if description.blank?
		_display = RatingRule.charge_type_descriptions[description]
    _display.presence || description.humanize
	end

	def contract_rate_for(chargeable, description)
    cl_rrs =  chargeable.charge_line_items.where("rating_rule_id is not null and description = ?", description).map(&:rating_rule).compact.uniq
    case cl_rrs.size
    when 2..Float::INFINITY then "Multiple"
    when 1
      cl_rr = cl_rrs.last
      "#{cl_rr.forward_transportation_charges_per_unit} #{display_unit(cl_rr.unit)}"
    else " "
    end
	end

  def display_unit(unit)
    case
    when unit.nil? || unit == RatingRule::ABSOLUTE
      ""
    when RatingRule.percentage_unit_types.include?(unit)
      unit.gsub(/^\% /, '% of ')
    else
      "/ " + unit.gsub(/^Per /, '').singularize
    end
  end

	def edit_reconcilable_link(rec_det, type)
		return nil if !can_edit_reconcilable_by_type?(rec_det, type)
		link_to image_tag('edit_small.png', :alt => 'Edit', :title => 'Edit Data', :class => 'tipsy_tag'), 
		get_reconcilable_type_based_link(rec_det, type)
	end

	def can_edit_reconcilable_by_type?(rec_det, type)
		return false if !can_edit_reconcilable?(rec_det)
		chargeable = rec_det.reconcilable
		case type
		when :weight then chargeable.is_a?(Lr)
		when :vehicle then chargeable.is_full_load?
		when :product then chargeable.is_a?(Lr)
		else false	
		end
	end

	def get_reconcilable_type_based_link(rec_det, type)
		chargeable = rec_det.reconcilable
		case type
		when :weight then edit_reconcilable_reconcile_detail_path(rec_det, weight: true)
		when :vehicle then edit_reconcilable_reconcile_detail_path(rec_det, vehicle: true)
		when :product then edit_reconcilable_reconcile_detail_path(rec_det, product: true)
		else reconcile_detail_path(rec_det)			
		end
	end

	def can_edit_reconcilable?(rec_det)
		[ReconcileDetail::PENDING, ReconcileDetail::IN_PROGRESS].include?(rec_det.try(:state)) || (rec_det&.state == ReconcileDetail::ERROR && rec_det&.reason.to_s.starts_with?(ReconcileDetail::ERR_REASON_ALREADY_PROCESSED))
	end
end
