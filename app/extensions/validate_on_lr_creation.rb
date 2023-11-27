class ValidateOnLrCreation
  
  INTERVAL_DAYS = 3

  def validate_lr_create(params)
    lr = params[:lr]
    user = params[:user]
    base_date = lr.ready_for_pickup_at.presence || Time.current
    unless (user.present? && user.has_privilege?(:bypass_date_validations_on_lr_create))
    	interval = INTERVAL_DAYS.present? ? INTERVAL_DAYS : nil
    	if interval.present?
    	  max_date = Time.current + interval.days
    	  min_date = Time.current - interval.days
    	  if ((base_date > max_date) || (base_date < min_date))
    	  	lr.errors.add(:base, "Ready for pickup date cannot be over or under #{INTERVAL_DAYS} days from current date", lr)
    	  end
    	end
    end
  end

end
