class ValidateEventCustomExt

  PAST_INTERVAL_DAYS = 1

  def validate_event(params)
    event = params[:event]
    user = params[:user]
    validate_dispatch(event, user) if event.try(:event_type) == Event::DISPATCHED
  end

  def validate_dispatch(event, user)
    return unless event.present? && event.event_type == Event::DISPATCHED
    return if user.present? && user.has_privilege?(:bypass_date_validations_on_lr_create)

    base_date = event.occurred_at
    past_interval = PAST_INTERVAL_DAYS.present? ? PAST_INTERVAL_DAYS : nil
    if past_interval.present?
      min_date = Time.current - past_interval.days
      if ((base_date < min_date))
Rails.logger.info("dispatch validation failed: #{event.eventable_type}|#{user.try(:id)}|#{event.eventable_id}|#{base_date}|#{min_date}")
        event.errors.add(:base, "Event date cannot be less than #{PAST_INTERVAL_DAYS} days from current date") if user.present?
      end
    end
  end

end

