class AddTripTypeToTrackingRules < ActiveRecord::Migration
  def change
    add_column :ct_tracking_rules, :trip_type, :string, limit: 10
  end
end
