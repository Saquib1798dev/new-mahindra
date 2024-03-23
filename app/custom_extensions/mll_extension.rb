class MllExtension

  def split_draft_lr_based_on_do(params)
    lr=params[:lr]
#    unless  lr.number_of_packages == lr.total_units
#       lr.number_of_pieces = lr.total_units
#       lr.save!       
#    end
#    ids=lr.lr_contents.select{|c| c.delivery_order_number.present?}.group_by(&:delivery_order_number).map{|k,v| v.map(&:id)}
#    return if ids.count == 1 && lr.lr_contents.detect{|lc| lc.delivery_order_number.blank?}.blank?
#    ids = ids.drop(1)
#    return if ids.blank?
#    ids.each do |d|
#      d = d.is_a?(Array) ? d :[d]
#      next if d.reject(&:blank?).blank?
#      lr=lr.reload
#      lr.draft_split_lr_creation(d.flatten)
#      lr=lr.reload
#      lr.skip_duplicate_invoice_check = true
#      lr.update_invoice_number!
#      lr.save!
#    end
    ids=lr.lr_contents.select{|c| c.delivery_order_number.present?}.group_by(&:delivery_order_number).map{|k,v| v.map(&:id)}
    lr.lr_contents.select{|c| c.delivery_order_number.present?}.map(&:delivery_order_number).uniq.each do |do_no|
      if lr.consignment_invoice.where(:delivery_order_number => do_no).blank?
        lr.consignment_invoice.create!(:delivery_order_number => do_no, :shipper_id => lr.shipper_id, :skip_lr_invoice_update => 'true')
      elsif lr.consignment_invoice.where(:delivery_order_number => do_no).present? && lr.consignment_invoice.where(:delivery_order_number => do_no, lr_id: lr.try(:id)).blank?
        ci = lr.consignment_invoice.where(:delivery_order_number => do_no).last
        ci.update_attributes(lr_id: lr.id)
      end
    end
    lr.save!
    return unless ids.count > 1
    ids = ids.drop(1)
    ids.each do |d|
      d = d.is_a?(Array) ? d :[d]
      next if d.reject(&:blank?).blank?
      lr.draft_split_lr_creation(d)
      lr.save!
      lr.skip_duplicate_invoice_check = true
      lr.update_invoice_number!
      lr.reload
    end
  end

  def consolidate_draft_lrs(event)
    manifest = event.eventable
    return if manifest.service_provider_id == 2 && !manifest.shipper_ids.detect{|e| [93726,98014].include?(e)}.present?
    Lr.transaction do
      group_lrs = manifest.added_lrs.select(&:is_draft?).group_by{|lr| "#{lr.consignor_address_id} | #{lr.provided_service_option_id} | #{lr.current_location_facility.try(:id)} | #{lr.consignee_address_id} | #{lr.display_package_items.present?} | #{lr.payment_mode} | #{lr.weight_measure} | #{lr.ref1.present? ? lr.ref1 : nil} | #{lr.ref2.present? ? lr.ref2 : nil}"}
      group_lrs.each do |k, v|
        next unless v.count > 1
        target_lr = v.first
        c_lrs = v.drop(1)
        c_lrs[0..-1].each do |c_lr|
          ci_values = []
          target_lr.copy_lr_contents_to_draft_cons_lr(target_lr, c_lr)
          c_lr.try(:force_cancel!)
        end
        target_lr.events.create!(:event_type => Event::CONSOLIDATED,
                       :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(target_lr.class.name, Event::CONSOLIDATED).try(:id),
                       :occurred_at => Time.current,
                       :event_location => target_lr.current_location, :description => "Consolidated"
                      )
      end
    end
  end

end
