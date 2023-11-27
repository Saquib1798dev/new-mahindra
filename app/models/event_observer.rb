class EventObserver < ActiveRecord::Observer
  observe :event
  EVENT_NOTIFIERS = [EventApiNotifier, EventSmsNotifier, EventShipxMessageNotifier, EventEmailNotifier, EventCustomNotifier]

  def after_create(event)
    if event.is_notifiable
      EVENT_NOTIFIERS.each do |notifier|
        notifier.new.schedule_notify(event)
      end
    end
  end
end
