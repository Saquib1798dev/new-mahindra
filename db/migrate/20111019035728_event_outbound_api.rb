class EventOutboundApi < ActiveRecord::Migration
  def self.up
    add_column :event_notification_subscriptions, :by_api, :boolean
    add_column :companies, :outbound_api_url, :string, :limit => 150
  end

  def self.down
    remove_column :event_notification_subscriptions, :by_api
    remove_column :companies, :outbound_api_url
  end
end
