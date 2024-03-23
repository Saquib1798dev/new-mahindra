class MnmOutboundValidateEventCustomExt

  PAST_INTERVAL_MINUTES = 30

  def validate_outbound_event(params)
    event = params[:event]
    user = params[:user]
    Rails.logger.info("Validate Event pass")
    validate_outbound_dispatch(event, user) if event.present? && event.try(:event_type) == Event::DISPATCHED
  end

  def validate_outbound_dispatch(event, user)
    return unless event.present? && event.event_type == Event::DISPATCHED
    return unless user.present? && user.has_privilege?(:bypass_date_validations_on_lr_create)

    base_date = event.occurred_at
    past_interval = PAST_INTERVAL_MINUTES.present? ? PAST_INTERVAL_MINUTES : nil
    if past_interval.present?
      min_date = (event.try(:created_at).presence || Time.now) - past_interval.minutes
      if ((base_date < min_date))
        event.errors.add(:base, "Event date cannot be less than #{PAST_INTERVAL_MINUTES} minutes from current date")
      end
    end
  end
end
