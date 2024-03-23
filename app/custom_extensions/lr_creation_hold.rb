class LrCreationHold

  def cod_and_to_pay_hold(event)
    lr = event.eventable
    if lr.is_cod? && lr.hold_for_type(ConsignmentHold::COD_HOLD).blank?
      Lr.transaction do
        lr.consignment_holds.build(hold_type: ConsignmentHold::COD_HOLD)
        lr.save
      end
    end

    if lr.is_master_to_pay? && lr.hold_for_type(ConsignmentHold::TO_PAY_HOLD).blank?
      Lr.transaction do
        lr.consignment_holds.build(hold_type: ConsignmentHold::TO_PAY_HOLD)
        lr.save
      end
    end
  end 
end
