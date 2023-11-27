class AddIsStopAndDropPointToStopSequences < ActiveRecord::Migration
  def self.up
    add_column :stop_sequences, :is_pickup_point, :boolean, :default => true
    add_column :stop_sequences, :is_drop_point, :boolean, :default => true
  end

  def self.down
    remove_column :stop_sequences, :is_pickup_point
    remove_column :stop_sequences, :is_drop_point
  end
end
