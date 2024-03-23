class ValidateOnLrCreationCustomExt
  
  B2C_SHIPPERS = ['TATACLIQ', 'KTA063401C','Jio','DLA162001C', 'BAJAJ ELEC','VICTAULIC','WELLNESS', 'FRESENIUS', 'KAESER', 'VICTAULIC', 'PEPPERMINT', 'TQS']
  FUTURE_INTERVAL_DAYS = 3
  PAST_INTERVAL_DAYS = 3

  def validate_lr_create(params)
    lr = params[:lr]
    return true if lr.shipper_id == 208254
    user = params[:user]
    base_date = lr.ready_for_pickup_at.presence || Time.current
    unless (user.present? && user.has_privilege?(:bypass_date_validations_on_lr_create))
      future_interval = FUTURE_INTERVAL_DAYS.present? ? FUTURE_INTERVAL_DAYS : nil
      past_interval = PAST_INTERVAL_DAYS.present? ? PAST_INTERVAL_DAYS : nil
      if future_interval.present? && past_interval.present?
        max_date = Time.current + future_interval.days
        min_date = Time.current - past_interval.days
        if ((base_date > max_date) || (base_date < min_date))
          lr.errors.add(:base, "Ready for pickup date cannot be over #{FUTURE_INTERVAL_DAYS} or under #{PAST_INTERVAL_DAYS} days from current date", lr)
        end
      end
    end

#Rails.logger.info("consignment creation validation: #{lr.shipper_id}, #{lr.consignee_company_id} #{lr.consignor_company_id}")
#    if lr.shipper.present? && !B2C_SHIPPERS.include?(lr.shipper.code)
#      valid_ids = [lr.shipper_id] + lr.shipper.customer_ids
#      lr.errors.add(:base, "Consignee is not a customer of shippper") if lr.consignee_company_id.blank? || !valid_ids.include?(lr.consignee_company_id)
#      lr.errors.add(:base, "Consignor is not a customer of shippper") if lr.consignor_company_id.blank? || !valid_ids.include?(lr.consignor_company_id)
#    end
  end
end
