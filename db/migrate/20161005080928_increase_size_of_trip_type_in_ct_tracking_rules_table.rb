class IncreaseSizeOfTripTypeInCtTrackingRulesTable < ActiveRecord::Migration
  def up
    change_column :ct_tracking_rules, :trip_type, :string, limit: 20
  end

  def down
    change_column :ct_tracking_rules, :trip_type, :string, limit: 10
  end
end
