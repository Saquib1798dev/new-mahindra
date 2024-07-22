class MnmValidateEventCustomExt

  PAST_INTERVAL_DAYS = 5

  def validate_event(params)
    event = params[:event]
    user = params[:user]
    Rails.logger.info("Validate Event pass")
    validate_dispatch(event, user) if event.present? && event.try(:event_type) == Event::DISPATCHED
  end

  def validate_dispatch(event, user)
    return unless event.present? && event.event_type == Event::DISPATCHED
    return if user.present? && user.has_privilege?(:bypass_date_validations_on_lr_create)

    base_date = event.occurred_at.day
    past_interval = PAST_INTERVAL_DAYS.present? ? PAST_INTERVAL_DAYS : nil
    if past_interval.present?
      # min_date = Time.current - past_interval.days
      min_date =  (event.created_at&.day || Time.current.day) - past_interval
      if ((base_date < min_date))
        event.errors.add(:base, "Event date cannot be less than #{PAST_INTERVAL_DAYS} days from current date")
      end
    end
  end
end
