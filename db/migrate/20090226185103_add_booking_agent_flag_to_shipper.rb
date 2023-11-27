class AddBookingAgentFlagToShipper < ActiveRecord::Migration
  def self.up
    add_column :companies, :is_booking_agent, :boolean
  end

  def self.down
    remove_column :companies, :is_booking_agent
  end
end
