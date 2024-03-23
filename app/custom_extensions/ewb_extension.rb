class EwbExtension
  def retrigger_failed_part_b(params)
    event = params[:event]
    Rails.logger.info("## Retrigger Part-B Extension called :: for this event => #{event.inspect}")
    if event.eventable_type == "TransportOrder" && event.description.present? && event.description.include?("PART-B Update")
      transport_order = TransportOrder.where(id: event.eventable_id).first
      retrigger_part_b(transport_order)
    end
  end
  def retrigger_part_b(transport_order)
    Rails.logger.info("## Retrigger Part-B :: extension for this transport order id : #{transport_order.try(:id)}")
    return unless transport_order.present?
    if transport_order.is_a?(Lr)
      cis = transport_order.consignment_invoice
      Rails.logger.info("## Retrigger Part-B Lr :: Consignment invoices are : #{cis.map(&:id)}")
      return unless cis.present?
        cis.each do |ci|
          ci.create_eway_record_for_part_b_process
        end
    elsif transport_order.is_a?(Manifest)
      lrs = transport_order.lrs
      return unless lrs.present?
      lrs.each do |lr|
        cis = lr.consignment_invoice
	Rails.logger.info("## Retrigger Part-B Manifest Lr: #{lr.try(:id)} :: Consignment invoices are : #{cis.map(&:id)}")
        cis.each do |ci|
          ci.create_eway_record_for_part_b_process
        end
      end
    end
  end
end
