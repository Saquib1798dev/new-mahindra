class CustomNotifierEventNotifier < ActiveRecord::Migration
  def change
    add_column  :event_notification_subscriptions, :by_custom, :boolean
  end
end
